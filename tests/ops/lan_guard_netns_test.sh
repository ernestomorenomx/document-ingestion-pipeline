# Behavioural test of brainvault-lan-guard in network namespaces (real nf_tables).
set -u
H=${1:?path to brainvault-lan-guard.sh}
fail=0; ok(){ echo "PASS $1"; }; bad(){ echo "FAIL $1"; fail=1; }
cleanup(){ pkill -f "echo_srv.py" 2>/dev/null; for n in srv lan ts ctr; do ip netns del $n 2>/dev/null; done; }
cleanup; trap cleanup EXIT
for n in srv lan ts ctr; do ip netns add $n; ip netns exec $n ip link set lo up; done
mk(){ # name_in_srv ip_srv peer_ns ip_peer
  ip link add v_$3 type veth peer name p_$3
  ip link set v_$3 netns srv name $1; ip link set p_$3 netns $3 name eth0
  ip netns exec srv ip addr add $2 dev $1; ip netns exec srv ip link set $1 up
  ip netns exec $3 ip addr add $4 dev eth0; ip netns exec $3 ip link set eth0 up; }
mk lanif 10.0.0.1/24 lan 10.0.0.2/24
mk tsif 10.77.1.1/24 ts 10.77.1.2/24
mk br0 172.18.0.1/24 ctr 172.18.0.5/24
ip netns exec lan ip route add default via 10.0.0.1
ip netns exec ts ip route add default via 10.77.1.1
ip netns exec ctr ip route add default via 172.18.0.1
ip netns exec srv sh -c 'echo 1 > /proc/sys/net/ipv4/ip_forward'
S="ip netns exec srv"
$S iptables -t nat -A PREROUTING -p tcp --dport 3001 -j DNAT --to-destination 172.18.0.5:8080
$S iptables -t nat -A PREROUTING -p tcp --dport 8080 -j DNAT --to-destination 172.18.0.5:8081
$S iptables -P FORWARD DROP
$S iptables -N DOCKER-USER; $S iptables -A FORWARD -j DOCKER-USER
$S iptables -A FORWARD -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT
$S iptables -A FORWARD -d 172.18.0.5 -p tcp -m multiport --dports 8080,8081 -j ACCEPT
cat > /tmp/echo_srv.py <<'PY'
import socket,threading,sys
port=int(sys.argv[1]); s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1)
s.bind(('172.18.0.5',port)); s.listen(20)
def h(c):
    while True:
        d=c.recv(100)
        if not d: break
        c.sendall(d)
while True:
    c,_=s.accept(); threading.Thread(target=h,args=(c,),daemon=True).start()
PY
ip netns exec ctr python3 /tmp/echo_srv.py 8080 & ip netns exec ctr python3 /tmp/echo_srv.py 8081 &
sleep 1
probe(){ ip netns exec $1 python3 -c "
import socket,sys
s=socket.socket(); s.settimeout(3)
try:
    s.connect(('$2',$3)); s.sendall(b'x'); print('OPEN' if s.recv(1)==b'x' else 'NOECHO')
except Exception as e: print('BLOCKED')
" 2>&1 | tail -1; }
exp(){ r=$(probe $2 $3 $4); [ "$r" = "$5" ] && ok "$1 ($r)" || bad "$1 (got $r want $5)"; }
exp "T1 before: LAN reaches 3001" lan 10.0.0.1 3001 OPEN
exp "T1 before: tailnet reaches 3001" ts 10.77.1.1 3001 OPEN
# long-lived session opened before the guard
ip netns exec lan python3 -c "
import socket,time,subprocess,sys
s=socket.socket(); s.settimeout(8); s.connect(('10.0.0.1',3001)); s.sendall(b'a'); assert s.recv(1)==b'a'
open('/tmp/sess_ready','w').write('1')
while not __import__('os').path.exists('/tmp/sess_go'): time.sleep(0.2)
s.sendall(b'b'); print('SESSION', 'SURVIVED' if s.recv(1)==b'b' else 'LOST')
" > /tmp/sess_out 2>&1 &
rm -f /tmp/sess_go /tmp/sess_ready 2>/dev/null; for i in 1 2 3 4 5 6 7 8 9 10; do [ -e /tmp/sess_ready ] && break; sleep 0.5; done
$S env LAN_IF=lanif PORTS="3001" sh $H apply && ok "T2 apply exit 0" || bad "T2 apply exit"
exp "T2 after: LAN blocked on 3001" lan 10.0.0.1 3001 BLOCKED
exp "T2 after: tailnet still reaches 3001" ts 10.77.1.1 3001 OPEN
exp "T2 after: LAN still reaches 8080 (not in PORTS)" lan 10.0.0.1 8080 OPEN
touch /tmp/sess_go; sleep 1.5; grep -q SURVIVED /tmp/sess_out && ok "T2 established session survives" || bad "T2 session: $(cat /tmp/sess_out)"
$S env LAN_IF=lanif PORTS="3001" sh $H apply; n=$($S iptables -S DOCKER-USER | grep -c bv-lan-guard); [ "$n" = 1 ] && ok "T3 idempotent (1 rule)" || bad "T3 rules=$n"
$S env LAN_IF=lanif PORTS="3001 8080" sh $H apply; n=$($S iptables -S DOCKER-USER | grep -c bv-lan-guard); [ "$n" = 2 ] && ok "T3b two ports, 2 rules" || bad "T3b rules=$n"
exp "T3b LAN blocked on 8080" lan 10.0.0.1 8080 BLOCKED
$S env LAN_IF=lanif PORTS="3001 8080" sh $H status | wc -l | grep -q 2 && ok "T3c status lists 2" || bad "T3c status"
$S env LAN_IF=lanif PORTS="3001 8080" sh $H remove; n=$($S iptables -S DOCKER-USER | grep -c bv-lan-guard); [ "$n" = 0 ] && ok "T4 remove leaves 0 rules" || bad "T4 rules=$n"
exp "T4 after remove: LAN reaches 3001 again" lan 10.0.0.1 3001 OPEN
# negative / mutation checks
$S env LAN_IF=tsif PORTS="3001" sh $H apply
exp "M1 wrong interface: tailnet blocked" ts 10.77.1.1 3001 BLOCKED
exp "M1 wrong interface: LAN open" lan 10.0.0.1 3001 OPEN
$S env LAN_IF=tsif PORTS="3001" sh $H remove
$S env LAN_IF=lanif PORTS="9999" sh $H apply
exp "M2 other port: LAN still open on 3001" lan 10.0.0.1 3001 OPEN
$S env LAN_IF=lanif PORTS="9999" sh $H remove
$S env LAN_IF= sh $H apply 2>/dev/null; [ $? = 2 ] && ok "M3 empty LAN_IF refused (exit 2)" || bad "M3"
$S sh $H bogus 2>/dev/null; true
# chain absent: helper creates it
$S iptables -F FORWARD; $S iptables -X DOCKER-USER 2>/dev/null
$S env LAN_IF=lanif PORTS="3001" sh $H apply && ok "M4 creates missing DOCKER-USER" || bad "M4"
# config file is honoured (the way sudo and systemd call it)
$S env LAN_IF=lanif PORTS="3001" sh $H apply
printf 'LAN_IF=lanif\nPORTS="3001"\n' > /tmp/lg_conf
$S env BV_LAN_GUARD_CONF=/tmp/lg_conf sh $H status | grep -q bv-lan-guard && ok "T5 status works with config file only" || bad "T5 status"
$S env BV_LAN_GUARD_CONF=/tmp/lg_conf sh $H remove; n=$($S iptables -S DOCKER-USER | grep -c bv-lan-guard); [ "$n" = 0 ] && ok "T5 remove works with config file only" || bad "T5 remove rules=$n"
echo; [ $fail = 0 ] && echo "ALL PASS" || echo "SOME FAILED"; exit $fail
