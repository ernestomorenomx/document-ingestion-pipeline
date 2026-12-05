# CR-015: Docker starts after the private-network daemon

- Date: 2026-11-03
- Findings addressed: BV-F-016 (supporting: containers published only on the private-network address need that address to exist when Docker starts at boot).
- Approved by: owner, in the working session
- Backup taken (required): None needed beyond the scheduled one: the change adds one systemd configuration file and touches no data. The scheduled backup of both databases kept running normally afterwards (observed in the journal on 2026-11-05).
- Change: Added a systemd drop-in for the Docker service with two lines: After=tailscaled.service and Wants=tailscaled.service. No container, image, network or data was modified.
- Rollback: Delete the drop-in file, run systemctl daemon-reload; the ordering reverts the next time Docker starts. Not used.
- Verification (required): Observed on 2026-11-05: the drop-in exists with exactly those two lines under [Unit]. NOT verified: behaviour across a real server reboot. No reboot has been done since the change.
- Residual risk: Untested at boot. After= orders Docker after the start of the Tailscale daemon, but that does not by itself guarantee the private-network interface already has its address when Docker tries to publish a port on it, so a race may remain. A planned reboot test (check that the container manager and the workflow engine come up bound to the private address) is needed before this change counts as verified.

## Addendum (2026-12-04)
The first reboot test after this change found that the workflow engine container failed to start because another container took its fixed internal address first (see CR-024). The ordering change itself held: Docker and Tailscale services, containers, listening ports and the LAN guard rules were identical before and after the reboot, except for that container. The reboot is therefore not yet fully verified.

## Addendum (2026-12-04)
The second reboot test showed that ordering Docker after the Tailscale service is not enough: the Tailscale address was not yet assigned when Docker tried to start containers published on it. See CR-025.

## Addendum (2026-12-05)
Reboot test completed after CR-024, CR-025 and CR-026. Observed in command output after the reboot: the Docker and Tailscale services, the full list of containers, the listening ports and the number of rules in the Docker user chain (3) matched the state before the reboot. The ordering change plus the wait step from CR-025 now give a clean boot.
