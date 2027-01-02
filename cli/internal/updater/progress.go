package updater

import (
	"fmt"
	"io"
	"os"
	"time"
)

// Reporter receives step and download progress updates during an upgrade.
// A nil Reporter is valid and discards all events.
type Reporter interface {
	Step(msg string)
	Progress(downloaded, total int64)
	ProgressDone()
}

// IsTerminal reports whether f is attached to a character device (TTY).
func IsTerminal(f *os.File) bool {
	if f == nil {
		return false
	}
	fi, err := f.Stat()
	if err != nil {
		return false
	}
	return (fi.Mode() & os.ModeCharDevice) != 0
}

type writerReporter struct {
	w        io.Writer
	isTTY    bool
	lastDraw time.Time
	drewLine bool
	now      func() time.Time
}

// NewReporter returns a Reporter that writes step logs to w and, when isTTY is
// true, renders a single-line download progress bar.
func NewReporter(w io.Writer, isTTY bool) Reporter {
	return &writerReporter{
		w:     w,
		isTTY: isTTY,
		now:   time.Now,
	}
}

func (r *writerReporter) Step(msg string) {
	if r.drewLine {
		r.ProgressDone()
	}
	fmt.Fprintf(r.w, "==> %s\n", msg)
}

func (r *writerReporter) Progress(downloaded, total int64) {
	if !r.isTTY {
		return
	}
	now := r.now()
	if r.drewLine && downloaded < total && now.Sub(r.lastDraw) < 100*time.Millisecond {
		return
	}
	r.lastDraw = now
	r.drewLine = true
	fmt.Fprintf(r.w, "\r\033[K    %s", formatProgress(downloaded, total))
}

func (r *writerReporter) ProgressDone() {
	if !r.isTTY || !r.drewLine {
		return
	}
	r.drewLine = false
	fmt.Fprint(r.w, "\r\033[K")
}

func formatProgress(downloaded, total int64) string {
	if total <= 0 {
		return fmt.Sprintf("Downloading... %s", formatBytes(downloaded))
	}
	if downloaded > total {
		downloaded = total
	}
	pct := (downloaded * 100) / total
	return fmt.Sprintf("%3d%% (%s / %s)", pct, formatBytes(downloaded), formatBytes(total))
}

func formatBytes(b int64) string {
	const (
		kb = 1024
		mb = 1024 * kb
		gb = 1024 * mb
	)
	switch {
	case b >= gb:
		return fmt.Sprintf("%.1f GB", float64(b)/gb)
	case b >= mb:
		return fmt.Sprintf("%.1f MB", float64(b)/mb)
	case b >= kb:
		return fmt.Sprintf("%.1f KB", float64(b)/kb)
	default:
		return fmt.Sprintf("%d B", b)
	}
}

type progressWriter struct {
	rep        Reporter
	total      int64
	downloaded int64
}

func (p *progressWriter) Write(b []byte) (int, error) {
	p.downloaded += int64(len(b))
	if p.rep != nil {
		p.rep.Progress(p.downloaded, p.total)
	}
	return len(b), nil
}

func reportStep(rep Reporter, msg string) {
	if rep != nil {
		rep.Step(msg)
	}
}

func reportProgressDone(rep Reporter) {
	if rep != nil {
		rep.ProgressDone()
	}
}
