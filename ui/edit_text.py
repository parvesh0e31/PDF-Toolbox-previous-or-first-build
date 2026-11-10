
import math
import os
import tempfile
from pathlib import Path

import pypdfium2 as pdfium

from PySide6.QtCore import Qt, Signal
from PySide6.QtGui import QImage, QPixmap, QPainter, QPen
from PySide6.QtWidgets import (
    QDialog,
    QVBoxLayout,
    QHBoxLayout,
    QPushButton,
    QLabel,
    QLineEdit,
    QFileDialog,
    QMessageBox,
    QScrollArea,
    QWidget,
    QGroupBox,
)

from core.edit_text import find_text_matches, replace_existing_text


class PDFPageView(QLabel):
    word_clicked = Signal(str, object)

    def __init__(self):
        super().__init__()

        self.setAlignment(Qt.AlignmentFlag.AlignLeft)
        self.setStyleSheet("background-color: #777777;")
        self.setCursor(Qt.CursorShape.CrossCursor)

        self.document = None
        self.page = None
        self.text_page = None

        self.page_width = 0
        self.page_height = 0

        self.image_width = 0
        self.image_height = 0

        self.selected_box = None

    def load_page(self, pdf_path, page_number):
        self.close_document()

        self.document = pdfium.PdfDocument(str(pdf_path))
        self.page = self.document[page_number]
        self.text_page = self.page.get_textpage()

        self.page_width, self.page_height = self.page.get_size()

        bitmap = self.page.render(scale=1.5)
        image = bitmap.to_pil().convert("RGB")

        self.image_width, self.image_height = image.size

        qimage = QImage(
            image.tobytes(),
            image.width,
            image.height,
            image.width * 3,
            QImage.Format.Format_RGB888
        ).copy()

        self.setPixmap(QPixmap.fromImage(qimage))
        self.resize(image.width, image.height)

        self.selected_box = None

    def close_document(self):
        for obj_name in ("text_page", "page", "document"):
            obj = getattr(self, obj_name, None)

            if obj is not None:
                close_method = getattr(obj, "close", None)

                if callable(close_method):
                    try:
                        close_method()
                    except Exception:
                        pass

                setattr(self, obj_name, None)

    def mousePressEvent(self, event):
        if self.text_page is None:
            return

        if event.button() != Qt.MouseButton.LeftButton:
            return

        pixel_x = event.position().x()
        pixel_y = event.position().y()

        pdf_x = pixel_x * self.page_width / self.image_width

        pdf_y = (
            self.page_height
            - pixel_y * self.page_height / self.image_height
        )

        count = self.text_page.count_chars()

        clicked_index = None

        for index in range(count):
            character = self.text_page.get_text_range(index, 1)

            if not character or character.isspace():
                continue

            box = self.text_page.get_charbox(index)

            if not box:
                continue

            left, bottom, right, top = box

            if (
                left - 1 <= pdf_x <= right + 1
                and bottom - 1 <= pdf_y <= top + 1
            ):
                clicked_index = index
                break

        if clicked_index is None:
            return

        characters = [
            self.text_page.get_text_range(index, 1)
            for index in range(count)
        ]

        if not characters[clicked_index].strip():
            return

        start = clicked_index
        end = clicked_index

        while start > 0 and not characters[start - 1].isspace():
            start -= 1

        while end + 1 < count and not characters[end + 1].isspace():
            end += 1

        word = "".join(characters[start:end + 1]).strip()

        if not word:
            return

        boxes = []

        for index in range(start, end + 1):
            character = characters[index]

            if character.isspace():
                continue

            box = self.text_page.get_charbox(index)

            if box:
                boxes.append(box)

        if not boxes:
            return

        selected_box = (
            min(box[0] for box in boxes),
            min(box[1] for box in boxes),
            max(box[2] for box in boxes),
            max(box[3] for box in boxes),
        )

        self.selected_box = selected_box
        self.update()

        self.word_clicked.emit(word, selected_box)

    def paintEvent(self, event):
        super().paintEvent(event)

        if not self.selected_box:
            return

        if self.image_width == 0 or self.image_height == 0:
            return

        left, bottom, right, top = self.selected_box

        x = left * self.image_width / self.page_width
        y = (
            self.page_height - top
        ) * self.image_height / self.page_height

        width = (
            right - left
        ) * self.image_width / self.page_width

        height = (
            top - bottom
        ) * self.image_height / self.page_height

        painter = QPainter(self)
        painter.setPen(
            QPen(
                Qt.GlobalColor.blue,
                2,
                Qt.PenStyle.SolidLine
            )
        )
        painter.drawRect(
            round(x),
            round(y),
            max(1, round(width)),
            max(1, round(height))
        )
        painter.end()


class EditTextDialog(QDialog):

    def __init__(self, parent=None):
        super().__init__(parent)

        self.setWindowTitle("Edit Existing PDF Text")
        self.resize(1100, 800)

        self.original_path = None
        self.current_path = None
        self.output_path = None

        self.page_number = 0
        self.total_pages = 0

        self.selected_match = None
        self.selected_word = ""

        self.init_ui()

    def init_ui(self):
        main_layout = QVBoxLayout(self)

        # Top toolbar
        toolbar = QHBoxLayout()

        self.open_button = QPushButton("Open PDF")
        self.open_button.clicked.connect(self.open_pdf)

        self.previous_button = QPushButton("Previous")
        self.previous_button.clicked.connect(self.previous_page)

        self.page_label = QLabel("No PDF opened")

        self.next_button = QPushButton("Next")
        self.next_button.clicked.connect(self.next_page)

        toolbar.addWidget(self.open_button)
        toolbar.addWidget(self.previous_button)
        toolbar.addWidget(self.page_label)
        toolbar.addWidget(self.next_button)

        main_layout.addLayout(toolbar)

        # PDF preview
        self.page_view = PDFPageView()
        self.page_view.word_clicked.connect(self.select_word)

        self.scroll_area = QScrollArea()
        self.scroll_area.setWidget(self.page_view)
        self.scroll_area.setWidgetResizable(False)

        main_layout.addWidget(self.scroll_area, 1)

        # Editing panel
        edit_group = QGroupBox("Edit Existing Text")
        edit_layout = QVBoxLayout(edit_group)

        edit_layout.addWidget(QLabel("Selected text:"))

        self.selected_input = QLineEdit()
        self.selected_input.setReadOnly(True)
        self.selected_input.setPlaceholderText(
            "Click a word in the PDF preview"
        )

        edit_layout.addWidget(self.selected_input)

        edit_layout.addWidget(QLabel("Replace with:"))

        self.replacement_input = QLineEdit()
        self.replacement_input.setPlaceholderText(
            "Enter replacement text"
        )

        edit_layout.addWidget(self.replacement_input)

        button_layout = QHBoxLayout()

        self.replace_button = QPushButton("Replace Text")
        self.replace_button.clicked.connect(self.apply_replacement)

        button_layout.addWidget(self.replace_button)

        edit_layout.addLayout(button_layout)

        self.status_label = QLabel(
            "Open a PDF and click a word to select it."
        )
        self.status_label.setWordWrap(True)

        edit_layout.addWidget(self.status_label)

        main_layout.addWidget(edit_group)

        self.update_controls()

    def update_controls(self):
        has_pdf = self.current_path is not None

        self.previous_button.setEnabled(
            has_pdf and self.page_number > 0
        )

        self.next_button.setEnabled(
            has_pdf and self.page_number < self.total_pages - 1
        )

        self.replace_button.setEnabled(
            has_pdf and self.selected_match is not None
        )

        if has_pdf:
            self.page_label.setText(
                f"Page {self.page_number + 1} of {self.total_pages}"
            )
        else:
            self.page_label.setText("No PDF opened")

    def open_pdf(self):
        file_path, _ = QFileDialog.getOpenFileName(
            self,
            "Open PDF",
            "",
            "PDF Files (*.pdf)"
        )

        if not file_path:
            return

        try:
            document = pdfium.PdfDocument(file_path)
            page_count = len(document)
            document.close()

            if page_count == 0:
                raise ValueError("This PDF has no pages.")

            self.original_path = Path(file_path)
            self.current_path = Path(file_path)
            self.output_path = None

            self.page_number = 0
            self.total_pages = page_count

            self.selected_match = None
            self.selected_word = ""

            self.selected_input.clear()
            self.replacement_input.clear()

            self.show_page()

            self.status_label.setText(
                "Click an existing word in the PDF to select it."
            )

        except Exception as error:
            QMessageBox.critical(
                self,
                "PDF Error",
                str(error)
            )

        self.update_controls()

    def show_page(self):
        self.page_view.load_page(
            self.current_path,
            self.page_number
        )

        self.selected_match = None
        self.selected_word = ""

        self.selected_input.clear()
        self.replacement_input.clear()

        self.update_controls()

    def previous_page(self):
        if self.page_number > 0:
            self.page_number -= 1
            self.show_page()

    def next_page(self):
        if self.page_number < self.total_pages - 1:
            self.page_number += 1
            self.show_page()

    def select_word(self, word, clicked_box):
        try:
            matches = find_text_matches(
                self.current_path,
                word
            )

            page_matches = [
                match for match in matches
                if match.page_number == self.page_number
            ]

            if not page_matches:
                self.selected_match = None
                self.status_label.setText(
                    "This text could not be matched by the editing engine."
                )
                self.update_controls()
                return

            click_x = (clicked_box[0] + clicked_box[2]) / 2
            click_y = (clicked_box[1] + clicked_box[3]) / 2

            def distance(match):
                x0, y0, x1, y1 = match.bounding_box

                match_x = (x0 + x1) / 2
                match_y = (y0 + y1) / 2

                return math.hypot(
                    click_x - match_x,
                    click_y - match_y
                )

            self.selected_match = min(
                page_matches,
                key=distance
            )

            self.selected_word = word

            self.selected_input.setText(word)

            self.replacement_input.clear()
            self.replacement_input.setFocus()

            self.status_label.setText(
                "Text selected. Enter the replacement below."
            )

        except Exception as error:
            self.selected_match = None

            QMessageBox.warning(
                self,
                "Selection Error",
                str(error)
            )

        self.update_controls()

    def apply_replacement(self):
        if self.selected_match is None:
            return

        new_text = self.replacement_input.text()

        if not new_text.strip():
            QMessageBox.warning(
                self,
                "Missing Text",
                "Enter the replacement text."
            )
            return

        try:
            # Ask where to save the first edited version.
            if self.output_path is None:
                suggested = self.original_path.with_name(
                    self.original_path.stem + "_edited.pdf"
                )

                output, _ = QFileDialog.getSaveFileName(
                    self,
                    "Save Edited PDF",
                    str(suggested),
                    "PDF Files (*.pdf)"
                )

                if not output:
                    return

                if not output.lower().endswith(".pdf"):
                    output += ".pdf"

                destination = Path(output).expanduser().resolve()

                if destination == self.original_path.resolve():
                    QMessageBox.warning(
                        self,
                        "Invalid Destination",
                        "Please choose a new output filename."
                    )
                    return

                self.output_path = destination

            else:
                self.output_path.parent.mkdir(
                    parents=True,
                    exist_ok=True
                )

                # Use a temporary output so the current PDF
                # is not overwritten while it is being read.
                fd, temporary_path = tempfile.mkstemp(
                    suffix=".pdf",
                    dir=str(self.output_path.parent)
                )

                os.close(fd)

                destination = Path(temporary_path)

            try:
                result = replace_existing_text(
                    self.current_path,
                    self.selected_match,
                    new_text,
                    destination
                )

                if self.output_path is not None:
                    if destination != self.output_path:
                        os.replace(
                            str(destination),
                            str(self.output_path)
                        )

                self.current_path = self.output_path

            except Exception:
                if destination != self.output_path:
                    destination.unlink(missing_ok=True)
                raise

            report = result.fidelity_report

            self.page_view.close_document()

            self.selected_match = None
            self.selected_word = ""

            self.show_page()

            message = (
                "Text replaced successfully.\n\n"
                f"Saved: {self.output_path}\n\n"
                f"Font preserved: {report.font_preserved}\n"
                f"Overflow detected: {report.overflow_detected}\n"
                f"Missing glyphs: {report.glyphs_missing}"
            )

            QMessageBox.information(
                self,
                "Replacement Complete",
                message
            )

            self.status_label.setText(
                "Replacement complete. You can select another word."
            )

        except Exception as error:
            QMessageBox.critical(
                self,
                "Editing Error",
                str(error)
            )

        self.update_controls()

    def closeEvent(self, event):
        self.page_view.close_document()
        super().closeEvent(event)


def open_edit_text_dialog(parent=None):
    dialog = EditTextDialog(parent)
    dialog.exec()
