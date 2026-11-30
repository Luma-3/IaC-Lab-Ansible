#!/bin/bash
set -euo pipefail

GATEWAY_IP="${1:?Gateway IP missing}"
TARGET_IP="${2:?Target IP missing}"
TARGET_PORT="${3:?Target PORT missing}"

if ! iptables -C DOCKER-USER -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN 2>/dev/null; then
	iptables -I DOCKER-USER 1 -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN
fi

if ! iptables -C DOCKER-USER -p tcp -s "$GATEWAY_IP" -m conntrack --ctorigdstport "$TARGET_PORT" --ctdir ORIGINAL -j ACCEPT 2>/dev/null; then
	iptables -I DOCKER-USER 2 -p tcp -s "$GATEWAY_IP" -m conntrack --ctorigdstport "$TARGET_PORT" --ctdir ORIGINAL -j ACCEPT
fi

if ! iptables -C DOCKER-USER -p tcp -m conntrack --ctorigdstport "$TARGET_PORT" --ctdir ORIGINAL -j DROP 2>/dev/null; then
	iptables -A DOCKER-USER -p tcp -m conntrack --ctorigdstport "$TARGET_PORT" --ctdir ORIGINAL -j DROP
fi
