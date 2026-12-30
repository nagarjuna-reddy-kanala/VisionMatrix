import numpy as np

def run_case(name, size, dtype):
    rng = np.random.default_rng(42)
    low, high = (-100, 100) if dtype == np.int8 else (-1000, 1000)
    if name == "ZERO":
        A = np.zeros((size, size), dtype=dtype)
        B = np.zeros((size, size), dtype=dtype)
    elif name == "IDENTITY":
        A = np.eye(size, dtype=dtype)
        B = rng.integers(low, high, size=(size, size), dtype=dtype)
    else:
        A = rng.integers(low, high, size=(size, size), dtype=dtype)
        B = rng.integers(low, high, size=(size, size), dtype=dtype)
    C = A.astype(np.int32) @ B.astype(np.int32)
    print(f"=== {name} ({size}x{size}, {dtype.__name__}) ===")
    print("C (int32):\n", C)

for size in (2, 4):
    for dtype in (np.int8, np.int16):
        for case in ("ZERO", "IDENTITY", "RANDOM"):
            run_case(case, size, dtype)
