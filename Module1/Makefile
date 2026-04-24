CXX = g++
NVCC = nvcc

CXXFLAGS = -O3 -march=native
NVFLAGS = -O3 -arch=sm_70 -Xcompiler="-mavx2"

SCALAR_SRC = scalar.cpp
SIMD_MANUAL_SRC = avx2_version.cpp
CUDA_SRC = cuda_version.cu
VALIDATE_SRC = validate.cu

all: scalar auto_simd simd_manual cuda32

scalar:
	$(CXX) -O3 -o scalar $(SCALAR_SRC)

auto_simd:
	$(CXX) $(CXXFLAGS) -o auto_simd $(SCALAR_SRC)

simd_manual:
	$(CXX) $(CXXFLAGS) -mavx2 -o simd_manual $(SIMD_MANUAL_SRC)

cuda32:
	$(NVCC) $(NVFLAGS) -o cuda32 $(CUDA_SRC)

validate:
	$(NVCC) $(NVFLAGS) -o validate $(VALIDATE_SRC)

run: all
	@echo "==[SCALAR]=="
	./scalar
	@echo "\n==[AUTO SIMD]=="
	./auto_simd
	@echo "\n==[SIMD MANUAL]=="
	./simd_manual
	@echo "\n==[CUDA]=="
	./cuda32


run_validate: validate
	./validate 64 64

run_validate_args: validate
	./validate $(N) $(P)
full_run: all run run_validate

clean:
	rm -f scalar auto_simd simd_manual cuda32 validate