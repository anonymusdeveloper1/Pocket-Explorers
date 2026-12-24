class_name RoomCode
## Turns the host's LAN address into a six-digit room code and back.
##
## Why: iOS only lets an app broadcast on the local network with a restricted
## entitlement that Apple approves by hand. Plain unicast needs just the normal
## "allow local network" prompt. So the code itself carries the last byte of the
## host's address. The guest already knows the rest, because it is on the same
## network, and can contact the host directly without a broadcast.

const SPACE := 1_000_000
const OCTETS := 256
const NONCES := 3906 # 256 * 3906 = 999,936 codes
const MUL := 387_421 # coprime with 1,000,000 so the scramble can be undone
const ADD := 271_828


static func encode(last_octet: int, nonce: int) -> String:
	var raw := (nonce % NONCES) * OCTETS + (last_octet & 255)
	return "%06d" % ((raw * MUL + ADD) % SPACE)


## Returns the host's last address byte, or -1 if the code can not exist.
static func decode_octet(code: String) -> int:
	if code.length() != 6 or not code.is_valid_int():
		return -1
	var raw := posmod(code.to_int() - ADD, SPACE) * _inverse() % SPACE
	return raw % OCTETS if raw < OCTETS * NONCES else -1


static var _inv := 0


static func _inverse() -> int:
	if _inv == 0:
		var t := 0
		var new_t := 1
		var r := SPACE
		var new_r := MUL
		while new_r != 0:
			var q := r / new_r
			var tmp := t - q * new_t
			t = new_t
			new_t = tmp
			tmp = r - q * new_r
			r = new_r
			new_r = tmp
		_inv = posmod(t, SPACE)
	return _inv


## This device's private IPv4 addresses, the most likely Wi-Fi or hotspot first.
static func local_addresses() -> PackedStringArray:
	var scored: Array = []
	for itf: Dictionary in IP.get_local_interfaces():
		var label := (str(itf.get("friendly", "")) + " " + str(itf.get("name", ""))).to_lower()
		for addr: String in itf.get("addresses", []):
			if addr.contains(":") or not _is_private(addr):
				continue
			var score := 0
			if addr.begins_with("192.168."):
				score += 30
			elif addr.begins_with("172.20.10."):
				score += 28 # iPhone personal hotspot
			elif addr.begins_with("10."):
				score += 15
			for good in ["wlan", "wi-fi", "wifi", "ap0", "swlan", "en0", "bridge100", "ethernet"]:
				if label.contains(good):
					score += 20
					break
			for bad in ["vethernet", "virtual", "vmware", "docker", "wsl", "rmnet", "pdp_ip", "tun", "vpn", "bluetooth", "ccmni"]:
				if label.contains(bad):
					score -= 60
					break
			scored.append([score, addr])
	scored.sort_custom(func(a, b): return a[0] > b[0])
	var out := PackedStringArray()
	for s in scored:
		out.append(s[1])
	return out


static func _is_private(a: String) -> bool:
	if a.begins_with("192.168.") or a.begins_with("10."):
		return true
	if a.begins_with("172."):
		var second := a.get_slice(".", 1).to_int()
		return second >= 16 and second <= 31
	return false
