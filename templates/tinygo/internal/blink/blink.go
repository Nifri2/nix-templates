// Package blink plays on/off patterns on an output pin. It does not import machine:
// main.go passes in the real pin and clock, tests pass in fakes.
package blink

import "time"

// Pin is the part of machine.Pin this package needs.
type Pin interface {
	Set(high bool)
}

// Step is one state of the pin and how long it is held.
type Step struct {
	On  bool
	For time.Duration
}

// Heartbeat is two short pulses followed by a pause, one second in total.
var Heartbeat = []Step{
	{On: true, For: 100 * time.Millisecond},
	{On: false, For: 100 * time.Millisecond},
	{On: true, For: 100 * time.Millisecond},
	{On: false, For: 700 * time.Millisecond},
}

// Run plays pattern on pin, cycles times. A negative count repeats forever.
func Run(pin Pin, sleep func(time.Duration), pattern []Step, cycles int) {
	for i := 0; cycles < 0 || i < cycles; i++ {
		for _, s := range pattern {
			pin.Set(s.On)
			sleep(s.For)
		}
	}
}

// Total is the length of one cycle of pattern.
func Total(pattern []Step) time.Duration {
	var d time.Duration
	for _, s := range pattern {
		d += s.For
	}
	return d
}
