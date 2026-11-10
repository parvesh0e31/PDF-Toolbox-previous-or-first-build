
import inspect
from dataclasses import fields, is_dataclass

import pypdfium2 as pdfium
from pdf_edit_engine import get_text_layout, find

pdf_path = input("Enter ORIGINAL PDF path: ").strip()

print("\n--- PDF page dimensions ---")

doc = pdfium.PdfDocument(pdf_path)

for page_number in range(len(doc)):
    page = doc[page_number]
    print(f"Page {page_number + 1}: {page.get_size()}")
    page.close()

doc.close()

print("\n--- Text layout ---")

layout = get_text_layout(pdf_path)

print("Total text blocks:", len(layout))

if layout:
    print("TextBlock type:", type(layout[0]))
    print("Is dataclass:", is_dataclass(layout[0]))

    if is_dataclass(layout[0]):
        print("Fields:", [field.name for field in fields(layout[0])])

    print("\nFirst 15 text blocks:")

    for block in layout[:15]:
        print({
            "text": block.text,
            "x": block.x,
            "y": block.y,
            "width": block.width,
            "height": block.height,
            "font": block.font_name,
            "font_size": block.font_size,
            "page": block.page,
        })

print("\n--- Find existing text ---")

matches = find(pdf_path, "SUMMARY")

print("Matches:", len(matches))

for match in matches:
    print("Match type:", type(match))
    print("Match details:", repr(match))
    print("Match attributes:", getattr(match, "__dict__", None))
