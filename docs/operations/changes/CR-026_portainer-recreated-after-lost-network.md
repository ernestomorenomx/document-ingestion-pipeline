# CR-026: Portainer recreated after it lost its network

- Date: 2026-12-05
- Findings addressed: none open at the time; found after the second and third reboot tests. The owner may file a finding for it.
- Approved by: owner, typed approval at the script prompt on 2026-12-05
- Backup taken: the container configuration and a compressed copy of the data volume, taken immediately before the change. The archive was listed successfully and its SHA-256 was recorded in the checksum file.
- Problem: after the second reboot, the container manager failed to start (the Tailscale address was not assigned yet, see CR-025) and the owner started it by hand. From then on it ran with no network at all: its network list was empty and it published no ports, although its saved configuration still held the port published on the private address. A plain restart did not repair it. The workflow engine showed the same symptom on the same boot (it came back connected only to the default bridge) and was fixed by reconnecting it by hand.
- Change: the broken container was renamed, stopped and its automatic restart removed, and a new container was created from the same image ID with the same data volume, the same Docker socket mount and the same private-address port, with the restart policy set to always. The previous container is kept stopped as a rollback.
- Rollback: remove the new container, rename the previous one back, set its restart policy to always and start it. The script does this automatically if a check fails. Note that the previous container is the one without a network.
- Verification: the new container answered over HTTPS on its private address and has a network. The data volume is shared, so the existing configuration and users are unchanged. The boot behaviour is not part of this change and is verified by the reboot test.
- Residual risk: the cause of the lost network after a failed start is not known; CR-025 removes the known trigger, and the next reboot will show whether the symptom recurs. The previous container remains until the owner approves its removal.

## Addendum (2026-12-05)
Reboot test completed. The container manager started by itself with a network and its private-address port listening. Login to its interface after the reboot was not verified by command output.
