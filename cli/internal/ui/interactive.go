package ui

import (
	"bufio"
	"fmt"
	"io"
	"os"
	"strings"

	"github.com/mattn/go-isatty"
)

// IsInteractive checks if stdin and stdout are attached to a terminal.
func IsInteractive() bool {
	return isatty.IsTerminal(os.Stdin.Fd()) &&
		isatty.IsTerminal(os.Stdout.Fd()) &&
		os.Getenv("CI") == ""
}

// PromptConfirm asks a simple y/N confirmation question on stdin/stderr.
func PromptConfirm(title string, defaultVal bool) (bool, error) {
	return PromptConfirmFrom(os.Stdin, os.Stderr, title, defaultVal)
}

// PromptConfirmFrom asks a y/N confirmation question using the provided reader and writer.
func PromptConfirmFrom(r io.Reader, w io.Writer, title string, defaultVal bool) (bool, error) {
	suffix := "[y/N]"
	if defaultVal {
		suffix = "[Y/n]"
	}
	if _, err := fmt.Fprintf(w, "%s %s ", title, Dim(suffix)); err != nil {
		return false, err
	}

	reader := bufio.NewReader(r)
	line, err := reader.ReadString('\n')
	if err != nil && err != io.EOF {
		return false, err
	}

	answer := strings.ToLower(strings.TrimSpace(line))
	switch answer {
	case "":
		return defaultVal, nil
	case "y", "yes":
		return true, nil
	case "n", "no":
		return false, nil
	default:
		return false, nil
	}
}
