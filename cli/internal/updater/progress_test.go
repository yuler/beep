package updater

import (
	"bytes"
	"strings"
	"testing"
	"time"
)

func TestReporterNonTTY(t *testing.T) {
	var buf bytes.Buffer
	rep := NewReporter(&buf, false)
	rep.Step("Downloading beep")
	rep.Progress(512, 1024)
	rep.ProgressDone()
	rep.Step("Verifying SHA256 checksum")

	want := "==> Downloading beep\n==> Verifying SHA256 checksum\n"
	if buf.String() != want {
		t.Fatalf("got %q, want %q", buf.String(), want)
	}
}

func TestReporterTTY(t *testing.T) {
	var buf bytes.Buffer
	now := time.Now()
	rep := &writerReporter{
		w:     &buf,
		isTTY: true,
		now:   func() time.Time { return now },
	}
	rep.Step("Downloading beep")
	rep.Progress(512, 1024)
	// Throttled within 100ms
	rep.Progress(768, 1024)
	now = now.Add(150 * time.Millisecond)
	rep.Progress(1024, 1024)
	rep.ProgressDone()

	out := buf.String()
	if !strings.Contains(out, " 50% (512 B / 1.0 KB)") {
		t.Errorf("expected 50%% progress in %q", out)
	}
	if strings.Contains(out, " 75%") {
		t.Errorf("expected 75%% to be throttled in %q", out)
	}
	if !strings.Contains(out, "100% (1.0 KB / 1.0 KB)") {
		t.Errorf("expected 100%% progress in %q", out)
	}
}

func TestCompareURL(t *testing.T) {
	if got := CompareURL("yuler/beep", "0.2.1", "v0.3.0"); got != "https://github.com/yuler/beep/compare/v0.2.1...v0.3.0" {
		t.Errorf("CompareURL = %q", got)
	}
	if got := CompareURL("yuler/beep", "dev", "v0.3.0"); got != "" {
		t.Errorf("CompareURL(dev) = %q, want empty", got)
	}
	if got := CompareURL("yuler/beep", "0.3.0", "v0.3.0"); got != "" {
		t.Errorf("CompareURL(same) = %q, want empty", got)
	}
}
