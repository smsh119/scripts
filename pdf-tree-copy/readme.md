# PDF Copy Script

Copies all PDF files from `root_folder` into a new `output` folder, keeping the original folder structure.

## What it does

- Scans `root_folder` up to 3 folder levels deep (the `root_folder` folder itself plus up to 3 nested levels).
- Copies only `.pdf` files (any letter case). Other files are ignored.
- Recreates the folder structure exactly as-is, including `root_folder` itself, inside `output`.
- Creates folders only along paths that contain PDFs, so empty or non-PDF-only folders are skipped.
- Never modifies, moves, or deletes anything in `root_folder`; the original is only read.
- Aborts if the destination is `root_folder`, inside it, or a parent of it, so the output can never overwrite the originals.
- Existing PDFs in `output` are overwritten on re-run, making repeat runs safe.

## Files

- `copy-pdfs.cmd` - double-click launcher for Windows.
- `copy-pdfs.ps1` - the actual script (uses built-in Windows PowerShell; nothing to install).

Place both in `root_folder`, next to the `level1-*` folders.

## Usage

Double-click `copy-pdfs.cmd`, or from a Command Prompt in `root_folder`:

```bat
copy-pdfs.cmd
```

Preview without writing anything:

```bat
copy-pdfs.cmd -WhatIf
```

Optional arguments:

```bat
copy-pdfs.cmd -Source "D:\docs\level0" -Destination "D:\pdfs\output" -MaxDepth 3
```

## Result example

```
output/
└── level0/
    ├── level1-01/
    │   └── file1.pdf
    └── level1-02/
        └── level-03/
            ├── asset3.pdf
            └── file3.pdf
```

The script prints each copied file and a final summary (`PDFs found`, `Copied`, `Failed`).
