#include <iostream>
#include <vector>
#include <cstdint>
#include <immintrin.h>
#include <cuda_runtime.h>

void print_array(const std::string& name, const std::vector<uint32_t>& v) {
    std::cout << name << ":\n";
    for (size_t i = 0; i < v.size(); i++) {
        std::cout << v[i] << " ";
    }
    std::cout << "\n\n";
}

void scalar(const std::vector<uint64_t>& keys,
            std::vector<uint32_t>& part_id,
            uint64_t mask) {

    for (size_t i = 0; i < keys.size(); i++) {
        uint64_t h = keys[i];
        h ^= h >> 33;
        h ^= h << 21;
        h ^= h >> 7;
        part_id[i] = (uint32_t)(h & mask);
    }
}

void simd_manual(const std::vector<uint64_t>& keys,
                 std::vector<uint32_t>& part_id,
                 uint64_t mask) {

    __m256i m = _mm256_set1_epi64x(mask);

    size_t i = 0;
    size_t N = keys.size();

    for (; i + 4 <= N; i += 4) {

        __m256i v = _mm256_loadu_si256((__m256i*)&keys[i]);

        v = _mm256_xor_si256(v, _mm256_srli_epi64(v, 33));
        v = _mm256_xor_si256(v, _mm256_slli_epi64(v, 21));
        v = _mm256_xor_si256(v, _mm256_srli_epi64(v, 7));

        v = _mm256_and_si256(v, m);

        __m128i low  = _mm256_castsi256_si128(v);
        __m128i high = _mm256_extracti128_si256(v, 1);

        __m128i low32  = _mm_shuffle_epi32(low,  _MM_SHUFFLE(2,0,2,0));
        __m128i high32 = _mm_shuffle_epi32(high, _MM_SHUFFLE(2,0,2,0));

        __m128i packed = _mm_unpacklo_epi64(low32, high32);

        _mm_storeu_si128((__m128i*)&part_id[i], packed);
    }

    for (; i < N; i++) {
        uint64_t h = keys[i];
        h ^= h >> 33;
        h ^= h << 21;
        h ^= h >> 7;
        part_id[i] = (uint32_t)(h & mask);
    }
}

__global__ void cuda_kernel(uint64_t* keys,
                           uint32_t* out,
                           uint64_t mask,
                           size_t N) {

    int i = blockIdx.x * blockDim.x + threadIdx.x;

    if (i < N) {
        uint64_t h = keys[i];
        h ^= h >> 33;
        h ^= h << 21;
        h ^= h >> 7;
        out[i] = (uint32_t)(h & mask);
    }
}


void cuda_version(const std::vector<uint64_t>& keys,
                  std::vector<uint32_t>& part_id,
                  uint64_t mask) {

    size_t N = keys.size();

    uint64_t* d_keys;
    uint32_t* d_out;

    cudaMalloc(&d_keys, N * sizeof(uint64_t));
    cudaMalloc(&d_out, N * sizeof(uint32_t));

    cudaMemcpy(d_keys, keys.data(), N * sizeof(uint64_t), cudaMemcpyHostToDevice);

    int threads = 256;
    int blocks = (N + threads - 1) / threads;

    cuda_kernel<<<blocks, threads>>>(d_keys, d_out, mask, N);

    cudaMemcpy(part_id.data(), d_out, N * sizeof(uint32_t), cudaMemcpyDeviceToHost);

    cudaFree(d_keys);
    cudaFree(d_out);
}

int main(int argc, char* argv[]) {

    if (argc != 3) {
        std::cerr << "Usage: " << argv[0] << " N P\n";
        return 1;
    }

    size_t N = std::stoull(argv[1]);
    uint32_t P = std::stoul(argv[2]);

    if ((P & (P - 1)) != 0) {
        std::cerr << "Error: P must be a power of 2\n";
        return 1;
    }

    uint64_t mask = P - 1;

    std::cout << "Testing N=" << N << ", P=" << P << "\n";

    std::vector<uint64_t> keys(N);

    for (size_t i = 0; i < N; i++) {
        keys[i] = i << 10;
    }

    std::vector<uint32_t> part_id_scalar(N);
    std::vector<uint32_t> part_id_simd(N);
    std::vector<uint32_t> part_id_cuda(N);

    scalar(keys, part_id_scalar, mask);
    simd_manual(keys, part_id_simd, mask);
    cuda_version(keys, part_id_cuda, mask);

    if (N <= 64) {
        print_array("Scalar", part_id_scalar);
        print_array("SIMD  ", part_id_simd);
        print_array("CUDA  ", part_id_cuda);
    }

    for (size_t i = 0; i < N; i++) {

        if (part_id_scalar[i] != part_id_simd[i] ||
            part_id_scalar[i] != part_id_cuda[i]) {

            std::cout << "ERROR at i=" << i << "\n";
            return 1;
        }
    }

    std::cout << "OK: all implementations match\n";
}