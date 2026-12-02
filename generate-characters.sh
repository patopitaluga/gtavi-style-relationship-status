#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"

usage() {
  echo "Usage: $0" >&2
  echo "Uses jason-and-lucia.png as the composition template and character-1.jpg/character-2.jpg as the subjects." >&2
}

template="$script_dir/jason-and-lucia.png"
character_one="$script_dir/character-1.jpg"
character_two="$script_dir/character-2.jpg"
output="$script_dir/characters.png"

for input in "$character_one" "$character_two"; do
  if [[ ! -f "$input" ]]; then
    echo "Error: required image does not exist: $input" >&2
    exit 1
  fi
done

if [[ -z "${OPENAI_API_KEY:-}" && -f "$script_dir/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "$script_dir/.env"
  set +a
fi
if [[ -z "${OPENAI_API_KEY:-}" ]]; then
  echo "Error: set OPENAI_API_KEY in the environment or in $script_dir/.env." >&2
  exit 1
fi

command -v curl >/dev/null || { echo "Error: curl is required." >&2; exit 1; }
command -v jq >/dev/null || { echo "Error: jq is required." >&2; exit 1; }
command -v base64 >/dev/null || { echo "Error: base64 is required." >&2; exit 1; }

prompt="$(cat <<'PROMPT'
Use jason-and-lucia.png as the exact composition and style template. Replace the two subjects with the real people in character-1.jpg and character-2.jpg: character-1.jpg replaces the left subject, and character-2.jpg replaces the right subject.

Preserve the template's square 1:1 aspect ratio, framing, transparent cutout, positions, poses, proportions, camera angle, and the relationship between the two subjects. Preserve the GTA VI/Grand Theft Auto art and video-game promotional style of the template, while using the new subjects' actual faces and identities from the reference photos. Do not turn the references into unrelated illustrations or swap which subject appears on each side.

Keep both subjects shown from the legs up in every output: frame each subject starting around the upper thigh, and never show knees or shoes. Keep the template's relative heights and height difference exactly as it is, even when the reference subjects differ significantly in height. Do not alter, crop, or equalize the relative height of the two subjects to accommodate the leg-up framing. Keep both subjects fully visible within the leg-up framing and maintain their body silhouettes, hands, and poses as compatible with the template. Re-render the clothing and accessories so they fit the two replacement subjects naturally while retaining the polished modern GTA character-promo aesthetic. Do not add text, logos, watermarks, props, or extra people. Preserve the template's transparent/background behavior.

If either reference subject is a child, preserve the child\'s realistic age-appropriate height and proportions. Never make a child taller or elongate their body to match the adult or preserve the template's composition. Keep the child visibly short, even if this breaks the template's composition or relative-height arrangement.

Use soft, low-contrast interior lighting from broad neutral-white light sources. Illuminate the subjects evenly, with gentle highlights and soft shadows. Avoid sunlight, direct outdoor lighting, harsh shadows, strong highlights, rim light, and high-contrast or cinematic lighting. Grade the overall image with cool, muted grey tones and a subtle blue-violet cast. Avoid yellow, amber, orange, or warm color casts while keeping skin tones believable within the cool palette.

Render the characters as polished modern PlayStation 5 game-quality 3D models: highly detailed but not fully photorealistic, with slightly smooth or subtle plastic-like skin and materials, clean stylized proportions, realistic digital textures, and believable in-game rendering. Keep the finish modern and premium rather than hyper-realistic, waxy, toy-like, or overly cartoonish.
PROMPT
)"

tmpdir="$(mktemp -d)"
cleanup() {
  rm -rf "$tmpdir"
}
trap cleanup EXIT

b64_template="$tmpdir/template.b64"
b64_character_one="$tmpdir/character-one.b64"
b64_character_two="$tmpdir/character-two.b64"
request_file="$tmpdir/request.json"
response_file="$tmpdir/response.json"
result_file="$tmpdir/result.b64"

base64 <"$template" | tr -d "\n" >"$b64_template"
base64 <"$character_one" | tr -d "\n" >"$b64_character_one"
base64 <"$character_two" | tr -d "\n" >"$b64_character_two"

jq -n \
  --arg prompt "$prompt" \
  --rawfile template "$b64_template" \
  --rawfile character_one "$b64_character_one" \
  --rawfile character_two "$b64_character_two" \
  '{
    model: "gpt-image-2.6-sunburst",
    prompt: $prompt,
    images: [
      {image_url: ("data:image/png;base64," + ($template | gsub("\n"; "")))},
      {image_url: ("data:image/jpeg;base64," + ($character_one | gsub("\n"; "")))},
      {image_url: ("data:image/jpeg;base64," + ($character_two | gsub("\n"; "")))}
    ],
    output_format: "png",
    size: "1024x1024"
  }' >"$request_file"

status_file="$tmpdir/status.txt"
(
curl -sS -w "%{http_code}" -o "$response_file" \
  https://api.openai.com/v1/images/edits \
  -H "Authorization: Bearer $OPENAI_API_KEY" \
  -H "Content-Type: application/json" \
  -d @"$request_file" >"$status_file"
) &
curl_pid=$!

for ((elapsed = 0; elapsed <= 30; elapsed++)); do
  if ! kill -0 "$curl_pid" 2>/dev/null; then
    break
  fi
  percentage=$((elapsed * 100 / 30))
  echo "Generating character image... ${percentage}%" >&2
  if (( elapsed < 30 )); then
    sleep 1
  fi
done

wait "$curl_pid"
status="$(cat "$status_file")"
echo "Generating character image... 100%" >&2
if [[ "$status" -lt 200 || "$status" -ge 300 ]]; then
  echo "Error: image API returned HTTP $status." >&2
  jq -r ".error.message // empty" "$response_file" >&2 || true
  exit 1
fi

jq -er ".data[0].b64_json | select(type == \"string\" and length > 0)" "$response_file" \
  | tr -d "\n" >"$result_file"
if [[ ! -s "$result_file" ]]; then
  echo "Error: the image API response did not contain a generated image." >&2
  exit 1
fi

decoded_image="$tmpdir/characters.png"
if base64 -D <"$result_file" >"$decoded_image" 2>/dev/null; then
  :
else
  base64 --decode <"$result_file" >"$decoded_image"
fi
if [[ ! -s "$decoded_image" ]]; then
  echo "Error: generated image is empty." >&2
  exit 1
fi

mkdir -p "$(dirname "$output")"
mv "$decoded_image" "$output"
echo "Generated character image (visually verify identity and template fidelity before use): $output"
