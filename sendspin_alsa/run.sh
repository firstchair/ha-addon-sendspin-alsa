#!/usr/bin/env sh
set -e

OPTIONS=/data/options.json

NAME=$(jq -r '.name // "USB Speaker"' "$OPTIONS")
AUDIO_DEVICE=$(jq -r '.audio_device // ""' "$OPTIONS")
AUDIO_FORMAT=$(jq -r '.audio_format // "pcm:48000:16:2"' "$OPTIONS")
STATIC_DELAY=$(jq -r '.static_delay_ms // ""' "$OPTIONS")
SERVER_URL=$(jq -r '.server_url // ""' "$OPTIONS")
LOG_LEVEL=$(jq -r '.log_level // "INFO"' "$OPTIONS")

# Point audio libraries at the Supervisor PulseAudio socket
export PULSE_SERVER=unix:/run/audio/pulse.sock

# Request a 200ms latency buffer from PulseAudio via the ALSA pulse plugin.
# Default is ~25ms which causes underruns in the cross-container audio path
# (sendspin -> ALSA -> pulse plugin -> hassio-audio container -> USB DAC).
export PULSE_LATENCY_MSEC=200

echo "=================================================="
echo "[sendspin-alsa] Audio environment diagnostics"
echo "=================================================="
echo "--- sendspin version ---"
pip show sendspin 2>/dev/null | grep -i '^version' || echo "(unknown)"
echo "--- env vars ---"
env | grep -iE "(pulse|audio|alsa)" || echo "(no audio-related env vars)"
echo "--- /run/audio ---"
ls -la /run/audio/ 2>/dev/null || echo "(no /run/audio)"
echo "--- pactl list sinks short ---"
pactl list sinks short 2>&1 | head -10 || true
echo "--- sendspin audio-devices list ---"
sendspin audio-devices list 2>&1 || true
echo "=================================================="

# Sendspin 9 bewaart naast de instellingen ook een vaste cryptografische
# identiteit (identity-daemon.json). Die bepaalt het client_id dat Music
# Assistant ziet. Daarom staat alles in /data: dat blijft bewaard bij een
# herstart of update. In de container zelf (~/.config) zou de speler na elke
# herstart als nieuw apparaat in Music Assistant verschijnen.
CONFIG_DIR="/data/sendspin"
SETTINGS="$CONFIG_DIR/settings-daemon.json"
mkdir -p "$CONFIG_DIR"
[ -s "$SETTINGS" ] || echo '{}' > "$SETTINGS"

# Leeg audio_device = null, dan kiest sendspin zelf het standaardapparaat.
if [ -z "$AUDIO_DEVICE" ]; then
  AUDIO_DEVICE_JSON="null"
else
  AUDIO_DEVICE_JSON=$(jq -n --arg d "$AUDIO_DEVICE" '$d')
fi

# De vertraging kan Music Assistant op afstand zetten (Sendspin Sync). Die
# waarde slaat sendspin op in het instellingenbestand. De optie in de addon
# overschrijft hem daarom alleen als je die optie zelf hebt veranderd sinds
# de vorige start; anders zou elke herstart de gemeten waarde wissen.
LAST_DELAY_FILE="$CONFIG_DIR/.static_delay_option"
LAST_DELAY=$(cat "$LAST_DELAY_FILE" 2>/dev/null || echo "")
if [ -n "$STATIC_DELAY" ] && [ "$STATIC_DELAY" != "$LAST_DELAY" ]; then
  echo "[sendspin-alsa] static_delay_ms changed (${LAST_DELAY:-none} -> $STATIC_DELAY), applying"
  DELAY_JSON="$STATIC_DELAY"
  echo "$STATIC_DELAY" > "$LAST_DELAY_FILE"
else
  DELAY_JSON="null"
fi

TMP="$SETTINGS.tmp"
jq \
  --arg name "$NAME" \
  --argjson audio_device "$AUDIO_DEVICE_JSON" \
  --arg audio_format "$AUDIO_FORMAT" \
  --arg server_url "$SERVER_URL" \
  --arg log_level "$LOG_LEVEL" \
  --argjson delay "$DELAY_JSON" \
  '. + {
      name: $name,
      audio_device: $audio_device,
      audio_format: $audio_format,
      last_server_url: $server_url,
      log_level: $log_level,
      use_mpris: false,
      use_hardware_volume: false
    }
    | if .static_delay_ms != null and .output_delay_ms == null
      then .output_delay_ms = .static_delay_ms else . end
    | del(.static_delay_ms)
    | if $delay != null then .output_delay_ms = $delay else . end' \
  "$SETTINGS" > "$TMP" && mv "$TMP" "$SETTINGS"

echo "[sendspin-alsa] Settings:"
cat "$SETTINGS"

echo "[sendspin-alsa] Starting daemon as: ${NAME}"
exec sendspin daemon --settings-dir "$CONFIG_DIR"
