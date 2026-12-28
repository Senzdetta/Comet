// https://github.com/Senzdetta/Comet

package vcore

import (
    "runtime"
    "strings"
)

func Language() string {
    v := runtime.Version()
    trimmed := strings.TrimPrefix(v, "go")
    if trimmed == v {
        return "Go " + v
    }
    return "Go v" + trimmed
}

// Copyright (c) 2026 Senzdetta