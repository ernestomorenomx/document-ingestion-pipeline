# BV-F-031: Container logs have no size limit

- Status: ARCHITECTURE RESOLVED / IMPLEMENTATION PENDING
- Priority: P2
- Component: ops
- Evidence (required): on 2026-12-19 a search for files over 1 GB on the root filesystem found the log of the messaging gateway container at 3,524,482,282 bytes. There is no global Docker daemon setting for log size, the logging driver is json-file, and every container listed showed an empty log configuration.
- Hypothesis (required): a container that writes constantly fills its log without limit. Disproved if a log rotation setting was already enforced for that container.
- Impact: disk pressure on a host that also holds the databases and the file-sharing service data; today 22 percent of the disk is used, so no outage, but the growth has no ceiling.
- Decision: a logrotate rule for all container logs, kept in `deploy/logrotate/brainvault-docker`: rotate above 100 MB, keep 3 compressed copies, copy-and-truncate so no container is restarted. A global setting in the Docker daemon file was not chosen because it applies only to containers created afterwards and needs a daemon restart, which restarts every service.
- Change record: CR-035.
- Verification (required to close): after the daily logrotate timer has run at least once on its own, no container log is over its limit by more than one day of growth, and the compressed copies are present.
- Remaining to close: the daily run of the timer has not been observed yet; the rule was applied and forced once by hand.
- Open question found while verifying: `docker logs --tail 1` on that container timed out after 30 seconds after the rotation; to be investigated separately and not assumed to be caused by the rule.
