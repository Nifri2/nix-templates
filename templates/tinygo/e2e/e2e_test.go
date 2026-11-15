// Package e2e runs the firmware logic end to end against a fake pin and clock.
//
// The same tests run in two tiers:
//
//	task test  host Go, fast, on every commit
//	task e2e   compiled by TinyGo and run on an emulated Cortex-M (QEMU)
//
// The second tier catches what host Go hides: TinyGo's runtime, its smaller standard
// library and 32-bit integers.
package e2e

import (
	"testing"
	"time"

	"projectname/internal/blink"
)

// recorder is a fake pin and clock. It logs every pin change with the time it happened.
type recorder struct {
	now    time.Duration
	events []event
}

type event struct {
	at time.Duration
	on bool
}

func (r *recorder) Set(high bool)         { r.events = append(r.events, event{r.now, high}) }
func (r *recorder) Sleep(d time.Duration) { r.now += d }

func (e event) String() string {
	if e.on {
		return e.at.String() + " on"
	}
	return e.at.String() + " off"
}

func ms(n int) time.Duration { return time.Duration(n) * time.Millisecond }

func TestHeartbeatTwoCycles(t *testing.T) {
	r := &recorder{}
	blink.Run(r, r.Sleep, blink.Heartbeat, 2)

	want := []event{
		{ms(0), true}, {ms(100), false}, {ms(200), true}, {ms(300), false},
		{ms(1000), true}, {ms(1100), false}, {ms(1200), true}, {ms(1300), false},
	}
	if len(r.events) != len(want) {
		t.Fatalf("got %d pin changes %v, want %d %v", len(r.events), r.events, len(want), want)
	}
	for i := range want {
		if r.events[i] != want[i] {
			t.Errorf("change %d: got %v, want %v", i, r.events[i], want[i])
		}
	}
	if r.now != 2*time.Second {
		t.Errorf("two cycles took %v, want 2s", r.now)
	}
}

func TestZeroCyclesDoesNothing(t *testing.T) {
	r := &recorder{}
	blink.Run(r, r.Sleep, blink.Heartbeat, 0)
	if len(r.events) != 0 || r.now != 0 {
		t.Fatalf("got %v after %v, want no pin changes", r.events, r.now)
	}
}
