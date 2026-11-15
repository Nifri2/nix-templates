package blink

import (
	"testing"
	"time"
)

func TestHeartbeatIsOneSecond(t *testing.T) {
	if got := Total(Heartbeat); got != time.Second {
		t.Fatalf("Total(Heartbeat) = %v, want 1s", got)
	}
}

func TestHeartbeatEndsOff(t *testing.T) {
	if Heartbeat[len(Heartbeat)-1].On {
		t.Fatal("the last step must switch the LED off, or it stays lit between cycles")
	}
}
