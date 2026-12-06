#!/usr/bin/env bash
# Runs on the server, as root, each time deploy.ps1 deploys, from the folder
# the uploaded bundle was unpacked to. Installs Godot if this version isn't
# there yet, installs the game if the bundle has a new build of it, and
# (re)starts the game server.
#
# Usage: setup.sh <godot-version> <game-port>
set -euo pipefail

godot_version=$1
game_port=$2
bundle=$(cd "$(dirname "$0")" && pwd)
install_dir=/opt/claw
godot_dir=$install_dir/godot-$godot_version
case $(uname -m) in
	aarch64) godot_name=Godot_v${godot_version}_linux.arm64 ;;
	*) godot_name=Godot_v${godot_version}_linux.x86_64 ;;
esac

if [ ! -x "$godot_dir/$godot_name" ]; then
	echo "Installing Godot $godot_version."
	if ! command -v unzip > /dev/null; then
		apt-get update -qq
		apt-get install -y -qq unzip > /dev/null
	fi
	download=$(mktemp -d)
	base=https://github.com/godotengine/godot/releases/download/$godot_version
	(
		cd "$download"
		curl -fsSL -O "$base/$godot_name.zip" -O "$base/SHA512-SUMS.txt"
		grep " $godot_name.zip\$" SHA512-SUMS.txt | sha512sum -c --quiet -
		unzip -q "$godot_name.zip"
	)
	mkdir -p "$godot_dir"
	install -m 755 "$download/$godot_name" "$godot_dir/$godot_name"
	rm -rf "$download"
fi

# The game runs as its own unprivileged user.
id claw-game > /dev/null 2>&1 || useradd --system --home-dir /var/lib/claw-game --create-home --shell /usr/sbin/nologin claw-game

if [ -f "$bundle/claw.pck" ]; then
	install -m 644 "$bundle/claw.pck" "$install_dir/claw.pck"
	sha256sum "$install_dir/claw.pck" | cut -d ' ' -f 1 > "$install_dir/claw.pck.sha256"
fi
if [ ! -f "$install_dir/claw.pck" ]; then
	echo "The bundle has no game in it, and none is installed yet." >&2
	exit 1
fi
ln -sfn "$godot_dir/$godot_name" "$install_dir/godot"
install -m 644 "$bundle/claw-server.service" /etc/systemd/system/claw-server.service
rm -rf "$bundle"

systemctl daemon-reload
systemctl enable --quiet claw-server
systemctl restart claw-server

# Check it came up and is listening for players.
for _ in $(seq 1 20); do
	if ss -Hlun "sport = :$game_port" | grep -q .; then
		echo "The game server is listening on UDP port $game_port."
		exit 0
	fi
	sleep 1
done
echo "The game server didn't start listening. Its log:" >&2
journalctl -u claw-server -n 50 --no-pager >&2
exit 1
