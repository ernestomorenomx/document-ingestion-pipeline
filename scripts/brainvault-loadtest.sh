#!/bin/bash
# brainvault-loadtest (CR-023): put a synthetic lot of N documents in the input folder,
# wait until the pipeline has processed all of them, report throughput and duplicates,
# then remove every test row and file. Touches only rows and files whose name starts
# with the run prefix (bvload-<epoch>-).
# Usage: brainvault-loadtest.sh N [SCAN_EVERY]
#   N           number of documents, 1..200
#   SCAN_EVERY  every k-th document is a 3-page scanned PDF (default 4; 0 = text PDFs only)
# Settings come from ${BV_ENV:-$HOME/.brainvault.env}: INGEST (input base folder), PG (database container).
# Environment: BV_LOADTEST_TIMEOUT (seconds, default 3600), BV_LOADTEST_KEEP=1 (do not clean up),
#   BV_LOADTEST_APPROVED=<anything> (skip the typed approval, for scripted use).
set -u
SCAN_B64='JVBERi0xLjQKJSBjcmVhdGVkIGJ5IFBpbGxvdyBQREYgZHJpdmVyCjEwIDAgb2JqPDwKL1R5cGUgL0NhdGFsb2cKL1BhZ2VzIDExIDAgUgo+PmVuZG9iagoxMSAwIG9iajw8Ci9UeXBlIC9QYWdlcwovQ291bnQgMwovS2lkcyBbIDIgMCBSIDUgMCBSIDggMCBSIF0KPj5lbmRvYmoKMSAwIG9iajw8Ci9UeXBlIC9YT2JqZWN0Ci9TdWJ0eXBlIC9JbWFnZQovV2lkdGggMTI3NQovSGVpZ2h0IDE2NTAKL0ZpbHRlciBbIC9DQ0lUVEZheERlY29kZSBdCi9EZWNvZGVQYXJtcyBbIDw8Ci9LIC0xCi9CbGFja0lzMSB0cnVlCi9Db2x1bW5zIDEyNzUKL1Jvd3MgMTY1MAo+PiBdCi9CaXRzUGVyQ29tcG9uZW50IDEKL0NvbG9yU3BhY2UgL0RldmljZUdyYXkKL0xlbmd0aCAxODYyCj4+c3RyZWFtCiagdwK///////////////////////////////////////////////////////////////////////kFsFccgtgwPkDwVkEJZAiyfkMWSME7IEWQdBDQQQUcQY8hiyGXxBiyBeoglkCLIMcQawyC/kMWRAeE7X/wmEH/8H+EH/oN6v/QYQad6ffpp3+jgrtfIEX6OCtHgj/+bCv9HhH82BtAspO3V/6TpP3/t/oIN3/Tes2v/TaTaN7m10b37+je0m5tf120u/9en/v/7/1vv/3rf/9K/3/9/+n3/27Xv/290m+9Jv/0m0r7/xet//FL/f///33/u12/++0vb0v/0v9v+267/7x2+/b//bS+/23S3/20v3///9vf+Dv7/4PSvvSv0vSv+/2Qw0Ut/9kMP339/X9/3/DDj7+MMP/v/0o//vkQBtBUhhtb/hh6V76V8VpX+/4ba7/Dfv378L3/v8geBJT3+bAiQ0U49+PhTYEY/35sDaBZBtrv/BvT70+bAx0/7/f3/3/f///f9v7/27mw/vmw//mw/S7/f2/93IZ7Svb0r/0rb9v/9///ff3/9/3/IHhr3/f+R32q/ev/r/3/f7/979Xv1f/Vtpb//9//3W/fv/72vf7aXv/tpNqvvr/671v/f8f97aVXx1f/VtpcfthL3/bCTYS333/92GEt/Yr/9imKX9eQZfXYr5BgbQ2rXv+01V71f/Vtb+GF/+GEGC3/f/3DC/yB4KY4iIiJDOOQaBxERERERESGYOIjiIj/////////////////////5AzAwOQPDXHIHhpDkDwo5DSHIZAaQ+QPBWQQlkCLJ+QxZIwTsgRZEBmME7ILkEDFRDZxAuQQwDILgyFDIL1kGgMgoIIYrIF6yDgyVRDOGQXrIUwQ5gmDIVBCGMJ2v//hBweEH4QcGEGEHBwfBhBwf4T9BvV//4QdphP07TCDu+07/Qfo4K7XyBF/Ng1mwYo8Ec2Fejwjmw0jYGDwjmwrR4Ro8Ec2Fc2Fc2Bc2FaPCObCsgRZDUubAwcFZAi9J26v//Sfb0g36CDeG0EG0nw3hv20EG8N/pP9N6za//6Te6N7Sb9JvdJtJvff3Sb3/pv120u//+n7+v1vtbp++/tb7/X/3rf//Svf0m/p96dK99/en3//9u17//9/Sb/0r9K9//9K//2/xet//9L/0n/f90v//3//H7tdv//79L///+/////v7brv//x/bx9L9Lx//0v/79t0t//9L/S/b0ttLS0v9vS/b+Dv7///SSv/////S//4P2Qw0Ut///13//S/0tL1/S/ZDAvww4+/jkQDH9L+RAEEQ/hL/CWEpEC0vwl8iAofhhtb//8Ulf/xC/iFELiviF+GH4ba7//4W+Q5H/X9Vwvr8N+QPAkp7/NgRmwa/wo/mw0jYaPD/hw5sC4Xw/mw034Ntd///NhlP/+bC/5sLmwvmwb+bC/wb9/f///yGfP/b/29v/2/39v7//75sPv/S29K9vb/S2/2/f2//9yGe9K3/b/b3IZ7//b//f/3///9/////////8geGvf9//9rr3/+/2u+//v+Qb3/f7//7/Vuvtpe2k//+2l/9//9//9173/a/a3X/9r//+2l7//7a67a+9dvTa99+9d/tpff8f/7aXVtowvtpe2k2l/+2l/9/thL3//bCXu2F/YYS9hhJsJf/sMJf+2EvYr/+QYY7Fa7FcgwXsVuxTFb7yDKxW/yDGK9r3//a6tr9rtprvv2u/2vDC///DBe4YX4YXhhBgv/wwv/DC8geCmOIiIiIiQ2DiIkCBxESGmOIkM0chpDiIiIkNUcRERILjjiIiIiP/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////wAQAQLAAABAwABAAAA+wQAAAEBAwABAAAAcgYAAAIBAwABAAAAAQAAAAMBAwABAAAABAAAAAYBAwABAAAAAQAAABEBBAABAAAACAAAABYBAwABAAAAcgYAABcBBAABAAAArAYAABoBBQABAAAAPgcAABsBBQABAAAARgcAABwBAwABAAAAAQAAAAAAAACWAAAAAQAAAJYAAAABAAAACmVuZHN0cmVhbQplbmRvYmoKMiAwIG9iajw8Ci9SZXNvdXJjZXMgPDwKL1Byb2NTZXQgWyAvUERGIC9JbWFnZUIgXQovWE9iamVjdCA8PAovaW1hZ2UgMSAwIFIKPj4KPj4KL01lZGlhQm94IFsgMCAwIDYxMi4wIDc5Mi4wIF0KL0NvbnRlbnRzIDMgMCBSCi9UeXBlIC9QYWdlCi9QYXJlbnQgMTEgMCBSCj4+ZW5kb2JqCjMgMCBvYmo8PAovTGVuZ3RoIDQ3Cj4+c3RyZWFtCnEgNjEyLjAwMDAwMCAwIDAgNzkyLjAwMDAwMCAwIDAgY20gL2ltYWdlIERvIFEKCmVuZHN0cmVhbQplbmRvYmoKNCAwIG9iajw8Ci9UeXBlIC9YT2JqZWN0Ci9TdWJ0eXBlIC9JbWFnZQovV2lkdGggMTI3NQovSGVpZ2h0IDE2NTAKL0ZpbHRlciBbIC9DQ0lUVEZheERlY29kZSBdCi9EZWNvZGVQYXJtcyBbIDw8Ci9LIC0xCi9CbGFja0lzMSB0cnVlCi9Db2x1bW5zIDEyNzUKL1Jvd3MgMTY1MAo+PiBdCi9CaXRzUGVyQ29tcG9uZW50IDEKL0NvbG9yU3BhY2UgL0RldmljZUdyYXkKL0xlbmd0aCAxOTEyCj4+c3RyZWFtCiagdwK///////////////////////////////////////////////////////////////////////kFsFcchkg2DkDwKB8geCsghLIEWT8hiyRgnZAiyDoIaCCCjiDHkMWQz1EMVkG/EHshoshQyCgwVhB+IYshw8J2v/hMIP+Dg/UIPe8IPQb1f+gwg074dp3p96p6OCu18gRfo4K0eCP+bCubCvekeEZBpv6R4R6Tt1f+k6T9++G/VBBv10EG+m9Ztf+m0m0b3Nr7e6N7ukm95tPSb120u/9en/v3799b79Vv963//Sv9/9/1p/rqn9u17/9vdJvv/0m7pK/X0r8Xrf/xS/3//3999v37tdv/vtL2//S9f/0v7brv/vHb79L9tukvuvS9t0t/9tL9/XS/9vdf2+Dv7/4PSvv0vSvX/2/9kMNFLf/ZDD99+IWlu3X/Wl+GHH38YYf/fWEv/+//ww2t/ww9K9+HEJK9L91/8Ntd/hv375sKHW7f/7dfkDwJKe/zYESGinHv4bhx//1r+DbXf+Den37zYWnpf2v/v7/7/v97e3/v/+39/7dzYf377c2H/pft1pb+3/u5DPaV7f/pXpN/1q3/7//++//7t/9r/5A8Ne/7/yO+1X7/3X/99/+/3/736vf/6vSbS+rptL/7//ut+/X92+1/1tdtL3/20m1X3+u1/et1967/j/vbSq+PX6vSbS43ptLbCXv+2EmwlvvhL92NhhLqNhhLYr/9imKX+K3Xpiv2K2vf9pqr3hd1e1vtYYX/4YQYLf4L93DC9oMLIHgpjiIiIkM45BoHEREREREhmDiIkMsfEREf/////////////////////IGYGByB4a45A8NIcgeFHIaQ5DIDSHyB4KyCEsgRZPyGLJGCdkCLIgMxgnZBcggYqIbOIFyCGAZBcGQoZBesg0BkFBBDFZAvWQcGSqIZwyC9ZCmCHMEwZCoIQxhO1//8IODwg/CDgwgwg4OD4MIOD/CfoN6v//CDtMJ+naYQd32nf6D9HBXa+QIv5sGs2DFHgjmwr0eEc2GkbAweEc2FaPCNHgjmwrmwrmwLmwrR4RzYVkCLIalzYGDgrIEXpO3V//6T7ekG/QQbw2gg2k+G8N+2gg3hv9J/pvWbX//Sb3RvaTfpN7pNpN77+6Te/9N+u2l3//0/f1+t9rdP339rff6/+9b//6V7+k39PvTpXvv70+///t2vf//v6Tf+lfpXv//pX/+3+L1v//pf+k/7/ul//+//4/drt///fpf///3////9/bdd//+P7ePpfpeP/+l//ftulv//pf6X7eltpaWl/t6X7fwd/f//6SV/////6X//B+yGGilv//+u//6X+lpev6X7IYF+GHH38ciAY/pfyIAgiH8Jf4SwlIgWl+EvkQFD8MNrf//ikr/+IX8QohcV8Qvww/DbXf//C3yHI/6/quF9fhvyB4ElPf5sCM2DX+FH82GkbDR4f8OHNgXC+H82Gm/Btrv//5sMp//zYX/Nhc2F82DfzYX+Dfv7///+Qz5/7f+3t/+3+/t/f//fNh9/6W3pXt7f6W3+37+3//uQz3pW/7f7e5DPf/7f/7/+////v/////////kDw17/v//tde//3+133/9/yDe/7/f//f6t19tL20n//20v/v//v//uve/7X7W6//tf//20vf//bXXbX3rt6bXvv3rv9tL7/j//bS6ttGF9tL20m0v/20v/v9sJe//7YS92wv7DCXsMJNhL/9hhL/2wl7Ff/yDDHYrXYrkGC9it2KYrfeQZWK3+QYxXte//7XVtftdtNd9+13+14YX//4YL3DC/DC8MIMF/+GF/4YXkDwUxxERERESGwcREgQOIiQ0xxEhmjkNIcREREhqjiIiJBcccRERER/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////+ACACAAAsAAAEDAAEAAAD7BAAAAQEDAAEAAAByBgAAAgEDAAEAAAABAAAAAwEDAAEAAAAEAAAABgEDAAEAAAABAAAAEQEEAAEAAAAIAAAAFgEDAAEAAAByBgAAFwEEAAEAAADdBgAAGgEFAAEAAABwBwAAGwEFAAEAAAB4BwAAHAEDAAEAAAABAAAAAAAAAJYAAAABAAAAlgAAAAEAAAAKZW5kc3RyZWFtCmVuZG9iago1IDAgb2JqPDwKL1Jlc291cmNlcyA8PAovUHJvY1NldCBbIC9QREYgL0ltYWdlQiBdCi9YT2JqZWN0IDw8Ci9pbWFnZSA0IDAgUgo+Pgo+PgovTWVkaWFCb3ggWyAwIDAgNjEyLjAgNzkyLjAgXQovQ29udGVudHMgNiAwIFIKL1R5cGUgL1BhZ2UKL1BhcmVudCAxMSAwIFIKPj5lbmRvYmoKNiAwIG9iajw8Ci9MZW5ndGggNDcKPj5zdHJlYW0KcSA2MTIuMDAwMDAwIDAgMCA3OTIuMDAwMDAwIDAgMCBjbSAvaW1hZ2UgRG8gUQoKZW5kc3RyZWFtCmVuZG9iago3IDAgb2JqPDwKL1R5cGUgL1hPYmplY3QKL1N1YnR5cGUgL0ltYWdlCi9XaWR0aCAxMjc1Ci9IZWlnaHQgMTY1MAovRmlsdGVyIFsgL0NDSVRURmF4RGVjb2RlIF0KL0RlY29kZVBhcm1zIFsgPDwKL0sgLTEKL0JsYWNrSXMxIHRydWUKL0NvbHVtbnMgMTI3NQovUm93cyAxNjUwCj4+IF0KL0JpdHNQZXJDb21wb25lbnQgMQovQ29sb3JTcGFjZSAvRGV2aWNlR3JheQovTGVuZ3RoIDE5MTIKPj5zdHJlYW0KJqB3Ar//////////////////////////////////////////////////////////////////////+QWwVxyB4Ko+QPBWQQlkCLJ+QxZIwTsgRZB0ENBBBRxBjyGLIZRBDFkCLIMcQYrIPZAvZEBkEME7IEWRKyDgyQPCdr/4TCD/CD/g//4P9BvV/6DCDTvCD9O//7/RwV2vkCL9HBWjwR/o8Ef82FfzYbZsGPNhXNgXNgbAL0nbq/9J0n70n/w3//hv+m9Ztf+m0m0b3NrpN+je9//9/120u/9en/vp//v//v/3rf/9K/30r/9//9/9u17/9vdJvv39Jv////xet//FL/fS//////u12/++0vb+/S////+267/7x2+/H9v////bdLf/bS/fS/9L//S/g7+/+D0r7/0r////2Qw0Ut/9kMP33/99L//S/DDj7+MMP/v4/wl8iAy8eEpECkQBsFhhtb/hh6V7/pXEL/4hfhtrv8N+/f+9f/X5A8CSnv82BEhopx7/NgRjh/Nht5sCMObAubA2AXg213/g3p9/6c2F//zYX+/v/v+//7f/+3+39/7dzYf3382H7f/+3+/t/7uQz2le3uQz36V/////7//++//7////5A8Ne/7/yO+1X77X19//9/7/f/vfq99/6v/////7//ut++6/f////bS9/9tJtV99tfX7//7/v+P+9tKr420vq////9sJe/7YSbCW+7YS/f////Yr/9imKX9ivX3kGWQYGP7yDIgwNhWvf9pqr3a+r7//7/DC//DCDBb+GC/f////IHgpjiIiIkM45BoHEREg0jiIiIiIiIiIjiIj/////////////////////5AzAwOQPDXHIHhpDkDwo5DSHIZAaQ+QPBWQQlkCLJ+QxZIwTsgRZEBmME7ILkEDFRDZxAuQQwDILgyFDIL1kGgMgoIIYrIF6yDgyVRDOGQXrIUwQ5gmDIVBCGMJ2v//hBweEH4QcGEGEHBwfBhBwf4T9BvV//4QdphP07TCDu+07/Qfo4K7XyBF/Ng1mwYo8Ec2Fejwjmw0jYGDwjmwrR4Ro8Ec2Fc2Fc2Bc2FaPCObCsgRZDUubAwcFZAi9J26v//Sfb0g36CDeG0EG0nw3hv20EG8N/pP9N6za//6Te6N7Sb9JvdJtJvff3Sb3/pv120u//+n7+v1vtbp++/tb7/X/3rf//Svf0m/p96dK99/en3//9u17//9/Sb/0r9K9//9K//2/xet//9L/0n/f90v//3//H7tdv//79L///+/////v7brv//x/bx9L9Lx//0v/79t0t//9L/S/b0ttLS0v9vS/b+Dv7///SSv/////S//4P2Qw0Ut///13//S/0tL1/S/ZDAvww4+/jkQDH9L+RAEEQ/hL/CWEpEC0vwl8iAofhhtb//8Ulf/xC/iFELiviF+GH4ba7//4W+Q5H/X9Vwvr8N+QPAkp7/NgRmwa/wo/mw0jYaPD/hw5sC4Xw/mw034Ntd///NhlP/+bC/5sLmwvmwb+bC/wb9/f///yGfP/b/29v/2/39v7//75sPv/S29K9vb/S2/2/f2//9yGe9K3/b/b3IZ7//b//f/3///9/////////8geGvf9//9rr3/+/2u+//v+Qb3/f7//7/Vuvtpe2k//+2l/9//9//9173/a/a3X/9r//+2l7//7a67a+9dvTa99+9d/tpff8f/7aXVtowvtpe2k2l/+2l/9/thL3//bCXu2F/YYS9hhJsJf/sMJf+2EvYr/+QYY7Fa7FcgwXsVuxTFb7yDKxW/yDGK9r3//a6tr9rtprvv2u/2vDC///DBe4YX4YXhhBgv/wwv/DC8geCmOIiIiIiQ2DiIkCBxESGmOIkM0chpDiIiIkNUcRERILjjiIiIiP/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////wAQAQCwAAAQMAAQAAAPsEAAABAQMAAQAAAHIGAAACAQMAAQAAAAEAAAADAQMAAQAAAAQAAAAGAQMAAQAAAAEAAAARAQQAAQAAAAgAAAAWAQMAAQAAAHIGAAAXAQQAAQAAAN4GAAAaAQUAAQAAAHAHAAAbAQUAAQAAAHgHAAAcAQMAAQAAAAEAAAAAAAAAlgAAAAEAAACWAAAAAQAAAAplbmRzdHJlYW0KZW5kb2JqCjggMCBvYmo8PAovUmVzb3VyY2VzIDw8Ci9Qcm9jU2V0IFsgL1BERiAvSW1hZ2VCIF0KL1hPYmplY3QgPDwKL2ltYWdlIDcgMCBSCj4+Cj4+Ci9NZWRpYUJveCBbIDAgMCA2MTIuMCA3OTIuMCBdCi9Db250ZW50cyA5IDAgUgovVHlwZSAvUGFnZQovUGFyZW50IDExIDAgUgo+PmVuZG9iago5IDAgb2JqPDwKL0xlbmd0aCA0Nwo+PnN0cmVhbQpxIDYxMi4wMDAwMDAgMCAwIDc5Mi4wMDAwMDAgMCAwIGNtIC9pbWFnZSBEbyBRCgplbmRzdHJlYW0KZW5kb2JqCjEyIDAgb2JqPDwKL1RpdGxlICj+/wBzAGMAYQBuADMAYikKL0NyZWF0aW9uRGF0ZSAoRDoyMDI2MTEzMDAxMjQ0MlopCi9Nb2REYXRlIChEOjIwMjYxMTMwMDEyNDQyWikKPj5lbmRvYmoKeHJlZgowIDEzCjAwMDAwMDAwMDAgNjU1MzYgZiAKMDAwMDAwMDE1OSAwMDAwMCBuIAowMDAwMDAyMjY4IDAwMDAwIG4gCjAwMDAwMDI0MzEgMDAwMDAgbiAKMDAwMDAwMjUyNiAwMDAwMCBuIAowMDAwMDA0Njg1IDAwMDAwIG4gCjAwMDAwMDQ4NDggMDAwMDAgbiAKMDAwMDAwNDk0MyAwMDAwMCBuIAowMDAwMDA3MTAyIDAwMDAwIG4gCjAwMDAwMDcyNjUgMDAwMDAgbiAKMDAwMDAwMDA0MCAwMDAwMCBuIAowMDAwMDAwMDg5IDAwMDAwIG4gCjAwMDAwMDczNjAgMDAwMDAgbiAKdHJhaWxlcgo8PAovUm9vdCAxMCAwIFIKL1NpemUgMTMKL0luZm8gMTIgMCBSCj4+CnN0YXJ0eHJlZgo3NDY3CiUlRU9G'
N=${1:-}; EVERY=${2:-4}
case "$N" in ''|*[!0-9]*) echo "usage: $0 N [SCAN_EVERY]"; exit 2;; esac
case "$EVERY" in ''|*[!0-9]*) echo "SCAN_EVERY must be a number"; exit 2;; esac
[ "$N" -ge 1 ] && [ "$N" -le 200 ] || { echo "N must be between 1 and 200"; exit 2; }
ENVF=${BV_ENV:-$HOME/.brainvault.env}
[ -f "$ENVF" ] && . "$ENVF"
INGEST=${INGEST:-}; PG=${PG:-postgres-brainvault}; TIMEOUT=${BV_LOADTEST_TIMEOUT:-3600}
die(){ echo "ABORT: $1"; exit 1; }
[ -n "$INGEST" ] || die "INGEST is not set (put it in $ENVF)"
for d in _entrada _archivo _procesados; do [ -d "$INGEST/$d" ] && [ -w "$INGEST/$d" ] || die "no access to the $d folder"; done
q(){ docker exec "$PG" psql -U brainvault -X -q -At -v ON_ERROR_STOP=1 -d brainvault "$@" </dev/null; }
docker ps -q -f "name=^$PG$" | grep -q . || die "database container is not running"
command -v python3 >/dev/null && command -v base64 >/dev/null || die "python3 and base64 are required"
BUSY=$(q -c "select count(*) from processing_queue where status in ('queued','processing')") || die "cannot read the queue"
[ "$BUSY" = 0 ] || die "the queue has $BUSY active task(s); wait until it is idle"
[ "$(find "$INGEST/_entrada" -maxdepth 1 -name '*.procesando' | wc -l)" = 0 ] || die "a processing marker exists; something is running"
ls "$INGEST/_entrada" | grep -q '^bvload-' && die "load test files already in the input folder"
SCANS=0; [ "$EVERY" -gt 0 ] && SCANS=$((N / EVERY))
echo "Load test: $N documents ($((N - SCANS)) text PDFs, $SCANS scanned PDFs) into the input folder."
if [ -z "${BV_LOADTEST_APPROVED:-}" ]; then
  read -r -p "Type APRUEBO LOADTEST to start (anything else cancels): " A
  [ "$A" = "APRUEBO LOADTEST" ] || die "cancelled, nothing was written"
fi
RUN=bvload-$(date +%s)
W=$(mktemp -d); chmod 700 "$W"
cleanup(){
  if [ -z "${BV_LOADTEST_KEEP:-}" ]; then
    q -c "delete from processing_queue where document_id in (select id from document where original_name like '${RUN}-%'); delete from document where original_name like '${RUN}-%'" >/dev/null 2>&1
    rm -f "$INGEST"/_entrada/${RUN}-* "$INGEST"/_archivo/${RUN}-* "$INGEST"/_procesados/${RUN}-*
  fi
  rm -rf "$W"
}
trap cleanup EXIT
printf '%s' "$SCAN_B64" | base64 -d > "$W/scan.pdf"
RUN="$RUN" N="$N" EVERY="$EVERY" W="$W" python3 -I - <<'PYEOF' || die "cannot generate the files"
import os
run, n, every, w = os.environ["RUN"], int(os.environ["N"]), int(os.environ["EVERY"]), os.environ["W"]
scan = open(w + "/scan.pdf", "rb").read()
def text_pdf(text):
    stream = "BT /F1 12 Tf 72 720 Td (%s) Tj ET" % text
    objs = ["<< /Type /Catalog /Pages 2 0 R >>", "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>",
            "<< /Length %d >>\nstream\n%s\nendstream" % (len(stream), stream),
            "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"]
    out = "%PDF-1.4\n"; offs = []
    for i, o in enumerate(objs, 1):
        offs.append(len(out.encode("latin-1"))); out += "%d 0 obj\n%s\nendobj\n" % (i, o)
    x = len(out.encode("latin-1"))
    out += "xref\n0 %d\n0000000000 65535 f \n" % (len(objs) + 1) + "".join("%010d 00000 n \n" % o for o in offs)
    out += "trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n" % (len(objs) + 1, x)
    return out.encode("latin-1")
for i in range(1, n + 1):
    name = "%s-%03d.pdf" % (run, i)
    if every and i % every == 0:
        data = scan + ("\n%%%s-%d\n" % (run, i)).encode()
    else:
        data = text_pdf("BVLOAD %s %d synthetic text document written to measure throughput of the ingestion pipeline number %d" % (run, i, i))
    open(w + "/" + name, "wb").write(data)
PYEOF
: > "$W/hashes"
for f in "$W"/${RUN}-*.pdf; do sha256sum "$f" | cut -d' ' -f1 >> "$W/hashes"; done
[ "$(sort -u "$W/hashes" | wc -l)" = "$N" ] || die "generated files are not unique"
HLIST=$(sed "s/.*/'&'/" "$W/hashes" | paste -sd, -)
T0=$(date +%s)
for f in "$W"/${RUN}-*.pdf; do cp "$f" "$INGEST/_entrada/$(basename "$f")" && chmod 644 "$INGEST/_entrada/$(basename "$f")" || die "cannot copy files into the input folder"; done
echo "Files placed. Waiting (timeout ${TIMEOUT}s)..."
LAST=-1
while :; do
  EL=$(( $(date +%s) - T0 ))
  DONE=$(q -c "select count(*) from document d where d.hash_sha256 in ($HLIST) and d.status in ('ready','partial','low_confidence','quarantine') and exists (select 1 from processing_queue t where t.document_id=d.id and t.status in ('done','quarantine'))") || DONE=0
  [ "$DONE" != "$LAST" ] && { echo "  $DONE/$N done after ${EL}s"; LAST=$DONE; }
  [ "$DONE" -ge "$N" ] && break
  [ "$EL" -ge "$TIMEOUT" ] && break
  sleep 10
done
EL=$(( $(date +%s) - T0 ))
READY=$(q -c "select count(*) from document where hash_sha256 in ($HLIST) and status='ready'")
NDOC=$(q -c "select count(*) from document where original_name like '${RUN}-%'")
NQ=$(q -c "select count(*) from processing_queue where document_id in (select id from document where original_name like '${RUN}-%')")
MULTI=$(q -c "select count(*) from (select document_id from processing_queue where document_id in (select id from document where original_name like '${RUN}-%') group by document_id having count(*) > 1) x")
DUP=0
if [ "$NDOC" -gt "$N" ] || [ "$NQ" -gt "$NDOC" ] || [ "$MULTI" != 0 ]; then DUP=1; fi
PCT=$(q -c "select coalesce(round((percentile_cont(0.5) within group (order by extract(epoch from updated_at) - $T0))::numeric),0)||' '||coalesce(round((percentile_cont(0.95) within group (order by extract(epoch from updated_at) - $T0))::numeric),0) from document where hash_sha256 in ($HLIST)")
set -- $PCT
PH=0; [ "$EL" -gt 0 ] && PH=$(( DONE * 3600 / EL ))
echo "RESULT ok=$READY done=$DONE total=$N elapsed=$EL per_hour=$PH finish_p50=${1:-0} finish_p95=${2:-0} duplicates=$DUP"
[ "$READY" = "$N" ] && [ "$DUP" = 0 ] && exit 0
exit 1
