import os

# Configuration
ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../"))
OUTPUT_FILE = os.path.join(ROOT_DIR, "project_architecture.md")

# Dossiers à ignorer (Infrastructure & Cache)
IGNORE_DIRS = {
    ".git",
    ".idea",
    ".vscode",
    ".terraform",
    "__pycache__",
    "venv",
    "env",
    "node_modules",
    ".pytest_cache",
    "build",
    "dist",
    ".mypy_cache",
}

# Fichiers à ignorer
IGNORE_FILES = {
    ".DS_Store",
    "terraform.tfstate",
    "terraform.tfstate.backup",
    "project_architecture.md",
    "generate_architecture.py",
    ".terraform.lock.hcl",
}

# Extensions autorisées (Code & Config)
ALLOWED_EXTS = {
    ".tf",
    ".hcl",  # Terraform
    ".py",  # Python
    ".yaml",
    ".yml",  # Kubernetes / Config
    ".sql",  # SQL / dbt
    ".md",  # Documentation
    ".sh",  # Shell scripts
    ".json",  # Config JSON
    ".conf",
    ".properties",  # Configs diverses
    ".dockerignore",
    "Dockerfile",
    "Makefile",  # Ops
}


def is_ignored(path, is_dir=False):
    name = os.path.basename(path)
    if is_dir:
        return name in IGNORE_DIRS
    return name in IGNORE_FILES


def get_tree_structure(startpath):
    tree_str = "STRUCTURE DU PROJET\n===================\n"
    for root, dirs, files in os.walk(startpath):
        # Filtrer les dossiers in-place
        dirs[:] = [
            d for d in dirs if not is_ignored(os.path.join(root, d), is_dir=True)
        ]

        level = root.replace(startpath, "").count(os.sep)
        indent = " " * 4 * (level)
        tree_str += "{}{}/\n".format(indent, os.path.basename(root))
        subindent = " " * 4 * (level + 1)
        for f in files:
            if not is_ignored(f) and (
                os.path.splitext(f)[1] in ALLOWED_EXTS or f in ALLOWED_EXTS
            ):
                tree_str += "{}{}\n".format(subindent, f)
    return tree_str


def generate_context():
    print(f"🔄 Scan du projet depuis : {ROOT_DIR}")

    content_buffer = []

    # 1. En-tête et Arborescence
    content_buffer.append(f"# PROJET : Data Platform 200k\n# AUTO-GENERATED\n\n")
    content_buffer.append(get_tree_structure(ROOT_DIR))
    content_buffer.append(
        "\n================================================================================\n"
    )
    content_buffer.append("CONTENU DES FICHIERS\n")
    content_buffer.append(
        "================================================================================\n"
    )

    # 2. Contenu des fichiers
    file_count = 0
    for root, dirs, files in os.walk(ROOT_DIR):
        dirs[:] = [
            d for d in dirs if not is_ignored(os.path.join(root, d), is_dir=True)
        ]

        for file in files:
            if is_ignored(file):
                continue

            ext = os.path.splitext(file)[1]
            if ext in ALLOWED_EXTS or file in ALLOWED_EXTS:
                file_path = os.path.join(root, file)
                rel_path = os.path.relpath(file_path, ROOT_DIR)

                try:
                    with open(file_path, "r", encoding="utf-8") as f:
                        file_content = f.read()

                    content_buffer.append(f"\n--- [{rel_path}] ---\n")
                    content_buffer.append(file_content)
                    content_buffer.append("\n--------------------\n")
                    file_count += 1
                except Exception as e:
                    print(f"⚠️ Erreur lecture {rel_path}: {e}")

    # Écriture finale
    with open(OUTPUT_FILE, "w", encoding="utf-8") as f:
        f.write("".join(content_buffer))

    print(f"✅ Succès ! Fichier généré : {OUTPUT_FILE}")
    print(f"📄 Nombre de fichiers inclus : {file_count}")


if __name__ == "__main__":
    generate_context()
