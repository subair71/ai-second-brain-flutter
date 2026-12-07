"""Render a review sheet with each PDF reference alongside its actual Flutter test image."""
from pathlib import Path
import fitz
root=Path(__file__).resolve().parents[1]
pdf=fitz.open(root/'design-reference.pdf')
out=fitz.open()
for i in range(1,49):
 path=root/'build/screens'/f'screen-{i:02}.png'
 if not path.exists():raise SystemExit(f'Missing {path}. Run flutter test first.')
 page=out.new_page(width=868,height=912)
 page.insert_text((20,20),f'Screen {i:02}   /   PDF reference')
 page.insert_text((452,20),'Flutter widget test   /   fixture data')
 page.show_pdf_page(fitz.Rect(14,32,420,896),pdf,i+3,clip=fitz.Rect(10.5,10.5,315,658.5))
 page.insert_image(fitz.Rect(448,32,854,896),filename=str(path))
out.save(root/'build/side-by-side.pdf',garbage=4,deflate=True)
