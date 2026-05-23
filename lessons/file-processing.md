---
tags: [lesson, pdf, images, data-extraction]
date: 2026-04-13
---

# File Processing — Lessons Learned

## PDFs

### Image-based PDFs (no text layer)

Many official PDFs (credit reports, pay stubs, scanned forms) are image-based with no extractable text layer. `fitz.get_text()` returns empty strings for all pages.

**Solution:** Convert to PNG images at 200 DPI, then have the agent read them visually.

```python
import fitz
doc = fitz.open('report.pdf')
for i in range(len(doc)):
    pix = doc[i].get_pixmap(dpi=200)
    pix.save(f'page_{i+1:02d}.png')
```

- **Read 4 pages at a time** via the Read tool to avoid overwhelming context.
- **200 DPI is the sweet spot** — readable text without huge file sizes.

### General PDF Strategy

1. First try `fitz.get_text()` — if it returns content, use text extraction (faster, cheaper).
2. If empty, fall back to PNG conversion at 200 DPI.
3. Use the Read tool on the PNGs — Claude can read image content natively.
4. **Never use `pdftoppm` on Windows** — it's not available; use `pymupdf` instead.

## Images

- Claude Code can read PNG, JPG, HEIC natively via the Read tool.
- For batch processing, convert all pages first then read in groups of 4.
- 200 DPI is the sweet spot — readable text without huge file sizes.
