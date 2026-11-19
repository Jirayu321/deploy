# JBK Crane ingress root-cause investigation — 2026-11-02

## Proven failure

Manager 192.168.1.9 could not reach its own published TCP 3045 through either localhost or its LAN address. Worker 192.168.1.7 responded. Other services successfully traversed VXLAN to both workers; UFW was inactive. Service placement, ingress IPVS backend, and permanent IP neighbor entry matched the active task: 10.0.0.225, MAC 02:42:0a:00:00:e1, worker DockerSwarmWorker1-NEW.

In manager ingress overlay namespace 1-mos85ie8od, bridge FDB had the MAC's master br0 entry but lacked its VXLAN self permanent destination mapping to 192.168.1.7. A working endpoint MAC 02:42:0a:00:00:a9 had both entries. Packet headers showed SYNs reaching ingress and vxlan0 without replies.

## Controlled repair and verification

Added exactly the missing mapping:

```sh
nsenter --net=/var/run/docker/netns/1-mos85ie8od bridge fdb append 02:42:0a:00:00:e1 dev vxlan0 dst 192.168.1.7 self permanent
```

Immediately afterwards localhost and manager LAN IP returned HTTP 200 following the login redirect in approximately 0.006 seconds. No container restart, task replacement, firewall change, or database change was needed. This establishes the missing FDB destination as the immediate cause.

Restored Nginx upstream to 127.0.0.1:3045 after recovery. The original backup remains crane-service.appsystemyou.com.bak-20261102-jbkcrane; an additional pre-restoration backup ends in .bak-20261102-before-localhost.

The manual FDB mapping repairs runtime state for this task; it is not a durable daemon fix and must not be hardcoded into a startup script, since task IP/MAC/placement can change. If rollback of this mapping is necessary, delete only that exact self destination entry after confirming current task placement.

## Durable remediation and evidence limits

All three nodes run Docker Engine 29.4.0. Manager apt metadata offers docker-ce 5:29.9.2-1~ubuntu.24.04~noble. Docker 29.9.0 release notes include a fix for overlay peers becoming unreachable following rejoin/redeploy when a dynamic FDB entry prevents programming the permanent entry. Moby PR 53663 explains the exclusive-create race and changes programming to replace existing entries.

- https://docs.docker.com/engine/release-notes/29/#2990
- https://github.com/moby/moby/pull/53663

This is a plausible underlying software defect, not a proven historical trigger for this incident: the available two-day daemon journal did not contain matching Neighbor entry already present / failed to add peer errors. Do not claim that a specific redeploy or partition caused it.

Recommended durable work: prepare a rolling upgrade of all three nodes to the current supported 29.x patch containing the fix (29.9.2 available at investigation), audit replica counts and placement constraints and resource capacity first, back up Swarm manager state, confirm worker access and recovery procedures, upgrade workers one at a time and manager last, verify ingress and affected public endpoints after each node. This cluster has only one manager and many singleton services, so upgrades require a reviewed maintenance plan and may interrupt service. No package upgrade, drain, or Docker restart was performed during this investigation. No authenticated workflows or node-failure/redeploy simulation was performed.
