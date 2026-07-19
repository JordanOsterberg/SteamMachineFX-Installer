#!/bin/bash

CONTROL_FILE="leds.json"
INTERVAL="0.25"

while true; do
    if ! jq empty "$CONTROL_FILE" 2>/dev/null; then
        echo "Invalid JSON in $CONTROL_FILE" >&2
        sleep "$INTERVAL"
        continue
    fi

    enabled=$(jq -r '.enabled // false' "$CONTROL_FILE")

    if [[ "$enabled" != "true" ]]; then
        sleep "$INTERVAL"
        continue
    fi

    while IFS=$'\t' read -r index brightness color effect; do
        led="/sys/class/leds/valve-leds[$index]"

        if [[ ! -d "$led" ]]; then
            echo "LED $index does not exist: $led" >&2
            continue
        fi

        if [[ -n "$color" ]]; then
            printf '%s\n' "$color" > "$led/multi_intensity" ||
                echo "Failed to set color for LED $index" >&2
        fi

        if [[ -n "$effect" ]]; then
            if [[ -e "$led/effect" ]]; then
                printf '%s\n' "$effect" > "$led/effect" ||
                    echo "Failed to set effect for LED $index" >&2
            else
                echo "LED $index has no effect property: $led/effect" >&2
            fi
        fi

        printf '%s\n' "$brightness" > "$led/brightness" ||
            echo "Failed to set brightness for LED $index" >&2

    done < <(
        jq -r '
            .leds
            | to_entries[]
            | [
                .key,
                (.value.brightness // 0 | tostring),
                (
                    if .value.color == null
                    then ""
                    else (.value.color | join(" "))
                    end
                ),
                (.value.effect // "")
              ]
            | @tsv
        ' "$CONTROL_FILE"
    )

    sleep "$INTERVAL"
done
