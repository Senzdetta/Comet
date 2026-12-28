// https://github.com/Senzdetta/Comet

package version

import (
    "fmt"
    "github.com/Senzdetta/Comet/utils/vcore"
    "github.com/Senzdetta/Comet/utils/color"
)

func Execute() {
    fmt.Printf(
        "%s- %s%s %s-%s\n",
        color.DG, color.GG, vcore.Name, color.DG, color.N,
    )

    fmt.Printf(
        "%sVersion: %s%s%s\n",
        color.N, color.GG, vcore.Version, color.N,
    )

    fmt.Printf(
        "%sDeveloper: %s%s%s\n",
        color.N, color.GG, vcore.Developer, color.N,
    )

    fmt.Printf(
        "%sHomepage: %s%s%s\n",
        color.N, color.GG, vcore.Homepage, color.N,
    )

    fmt.Printf(
        "%sLanguage: %s%s%s\n",
        color.N, color.GG, vcore.Language(), color.N,
    )

    fmt.Printf(
        "%sRoot: %s%s%s\n",
        color.N, color.GG, vcore.Root(), color.N,
    )

    fmt.Printf(
        "%sExec: %s%s%s\n",
        color.N, color.GG, vcore.Exec(), color.N,
    )

    fmt.Printf(
        "%sSystem: %s%s%s\n",
        color.N, color.GG, vcore.System(), color.N,
    )

    fmt.Printf(
        "%sArch: %s%s%s\n",
        color.N, color.GG, vcore.Arch(), color.N,
    )
}

// Copyright (c) 2026 Senzdetta