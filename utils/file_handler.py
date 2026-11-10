
from pathlib import Path


def get_file_size(file_path):

    path = Path(file_path)

    if not path.is_file():
        raise FileNotFoundError("File not found.")

    return path.stat().st_size


def format_file_size(size):

    units = ["B", "KB", "MB", "GB"]

    size = float(size)

    for unit in units:
        if size < 1024 or unit == "GB":
            return f"{size:.2f} {unit}"

        size /= 1024
