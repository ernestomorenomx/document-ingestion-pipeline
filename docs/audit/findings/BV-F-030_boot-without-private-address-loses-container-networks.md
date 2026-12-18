# BV-F-030: Containers published on the private address fail at boot and lose their network attachments

- Status: OPEN
- Priority: P2
- Component: ops
- Evidence (required): at the boot of 2026-12-14 the Docker log shows failed binds of the orchestrator port and the container manager port on the private network address, with the message that the address cannot be assigned, because the private network client was logged out and had no address. Both containers exited (codes 128 and 2). After starting them by hand the orchestrator was attached only to the default network and could not resolve the database name; the container manager was running with no network and no published port, and a restart did not change it. CR-025 makes Docker wait for the address, which does not help when the address never appears.
- Hypothesis (required): when a container fails to start on the port bind, Docker drops its endpoints on user-defined networks, and a later start does not restore them. Disproved if a plain restart after an induced failed start restores the networks of both containers.
- Impact: a boot without the private address leaves the orchestrator and the container manager stopped, and starting them by hand gives a half-working orchestrator whose database steps fail while its schedule keeps reporting success on empty input.
- Decision: none yet. Options: publish on the loopback address behind the existing reverse proxy; create the containers with their networks as creation options and verify them; a boot check that compares the expected networks and ports of each container and alerts (see BV-F-029).
- Change record: CR-030 and CR-031 (manual repairs only; the finding stays OPEN). CR-031 recreated the container manager, which now runs on the default network; the orchestrator keeps the hand-made attachment to the database network after 3 days without a reboot. The reboot test without the private address is still to do.
- Verification (required to close): with the private network client stopped, reboot the server; start it again; show that every container ends with its expected networks and published ports without manual commands.
