# CR-025: Docker waits for the Tailscale address before starting containers

- Date: 2026-12-04
- Findings addressed: none open at the time; found by the second reboot test (after CR-015 and CR-024). The owner may file a finding for it.
- Approved by: owner, typed approval at the script prompt on 2026-12-04
- Backup taken: a copy of the Docker service drop-in directory taken immediately before the change. No container, image or database was touched.
- Problem: after the reboot, two containers that publish their port only on the Tailscale address (the workflow engine and the container manager) failed to start. The Docker log shows "failed to bind host port ...: cannot assign requested address" for both. The Docker service became active about 8 seconds after the Tailscale service was marked active, and the container start attempts happened a few seconds after that, before the Tailscale interface had its address. The ordering rule from CR-015 only orders the two services, it does not wait for the address. Docker does not retry a container that fails to start at boot, so both stayed down until the owner started them by hand. After that failed start the workflow engine was also found connected only to the default bridge network and not to the internal network; the owner reconnected it by hand with its fixed address. The cause of the lost network is not known.
- Change: a small script (scripts/brainvault-wait-tailscale.sh, installed in the system sbin folder) and a Docker drop-in that runs it as a pre-start step. The script waits up to 90 seconds for the Tailscale interface to have an IPv4 address and always exits successfully, so a missing or logged-out Tailscale delays Docker by at most 90 seconds and never blocks it. The drop-in is in deploy/systemd. Docker and the containers were not restarted.
- Rollback: delete the drop-in and the script, then run systemctl daemon-reload. The script does this automatically if a check fails. The previous drop-ins were copied before the change.
- Verification: systemd shows the pre-start step in the Docker unit; the script ran by hand and saw the address immediately (tailscale0 has an IPv4 address after 0s); Docker and the two containers stayed up. The boot behaviour is NOT verified yet: a third reboot test is pending and will be added as an addendum.
- Residual risk: the fix addresses the missing address only. If the cause of the lost internal network is something else, the workflow engine may again come up on the default bridge only after a failed start; the next reboot test will show whether it recurs. A container that fails to start for another reason at boot is still not retried.

## Addendum (2026-12-05)
After a failed start at boot, the container manager lost its network and published no ports; it was recreated with the same settings in CR-026.

## Addendum (2026-12-05)
Reboot test completed. The pre-start step waited 4 seconds for the Tailscale address, the first time the wait was actually needed. Both containers that publish on that address started by themselves, each with a network and its port. Verified from command output. Cause of the earlier lost network after a failed start remains unknown, but it did not recur.
