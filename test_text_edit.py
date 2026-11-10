
from pathlib import Path
from pdf_edit_engine import find, replace


def main():
    input_file = input("Enter the PDF file path: ").strip()
    old_text = input("Enter python test_text_edit.pythe existing text to replace: ")
    new_text = input("Enter the replacement text: ")

    input_path = Path(input_file).expanduser()

    if not input_path.is_file():
        print("Error: PDF file not found.")
        return

    if not old_text.strip() or not new_text.strip():
        print("Error: Both text fields are required.")
        return

    output_path = input_path.with_name(
        input_path.stem + "_edited.pdf"
    )

    print("\nSearching for text...")

    matches = find(str(input_path), old_text)

    if not matches:
        print("Text not found in this PDF.")
        return

    print(f"Found {len(matches)} matching location(s).")

    # Replace only the first matching occurrence for this test.
    result = replace(
        str(input_path),
        matches[0],
        new_text,
        str(output_path)
    )

    report = result.fidelity_report

    print("\nEditing completed.")
    print("Output:", output_path)
    print("Font preserved:", report.font_preserved)
    print("Overflow detected:", report.overflow_detected)
    print("Missing glyphs:", report.glyphs_missing)

    if report.overflow_detected or report.glyphs_missing:
        print("Warning: Review the edited PDF visually.")

    print("\nOpen the output PDF and inspect the replacement.")


if __name__ == "__main__":
    main()
