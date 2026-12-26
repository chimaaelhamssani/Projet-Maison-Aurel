from pathlib import Path
import runpy


if __name__ == "__main__":
    runpy.run_path(
        str(Path(__file__).with_name("generate_coherence_matrix_v5.py")),
        run_name="__main__",
    )
