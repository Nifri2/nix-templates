//go:build tinygo

// Command projectname is the firmware entry point. It wires the hardware to internal/,
// nothing else. Built only by TinyGo: host tools skip this file.
package main

import (
	"machine"
	"time"

	"projectname/internal/blink"
)

func main() {
	led := machine.LED
	led.Configure(machine.PinConfig{Mode: machine.PinOutput})
	blink.Run(led, time.Sleep, blink.Heartbeat, -1)
}
