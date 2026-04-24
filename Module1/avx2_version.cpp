#include <immintrin.h>
#include <iostream>
#include <vector>
#include <cstdint>
#include <chrono>
#include <algorithm>
#include <cmath>
#include <numeric>

using Clock = std::chrono::high_resolution_clock;

double median(std::vector<double> v) {
    std::sort(v.begin(), v.end());
    size_t n = v.size();
    return (n % 2 == 0) ? 0.5 * (v[n/2 - 1] + v[n/2]) : v[n/2];
}

double stddev(const std::vector<double>& v) {
    double mean = std::accumulate(v.begin(), v.end(), 0.0) / v.size();
    double var = 0.0;
    for (double x : v) {
        double d = x - mean;
        var += d * d;
    }
    return std::sqrt(var / v.size());
}

int main() {
    const size_t N = 100000000;
    const int runs = 5;

    std::vector<uint64_t> keys(N);
    std::vector<uint32_t> part_id(N); 

    for (size_t i = 0; i < N; i++) {
        keys[i] = i << 10;
    }

    std::cout << "P,Time(s),Throughput,Skew,StdDev\n";

    for (uint32_t P = 8; P <= 2048; P *= 2) {

        uint64_t mask = P - 1;
        std::vector<double> times;

        for (int r = 0; r < runs; r++) {

            auto start = Clock::now();

            __m256i m = _mm256_set1_epi64x(mask);

            size_t i = 0;

            for (; i + 4 <= N; i += 4) {

                __m256i v = _mm256_loadu_si256((__m256i*)&keys[i]);

                __m256i tmp1 = _mm256_srli_epi64(v, 33);
                v = _mm256_xor_si256(v, tmp1);

                __m256i tmp2 = _mm256_slli_epi64(v, 21);
                v = _mm256_xor_si256(v, tmp2);

                __m256i tmp3 = _mm256_srli_epi64(v, 7);
                v = _mm256_xor_si256(v, tmp3);

                v = _mm256_and_si256(v, m);

                    //64-> 32

                __m128i low  = _mm256_castsi256_si128(v);
                __m128i high = _mm256_extracti128_si256(v, 1);

                __m128i low32  = _mm_shuffle_epi32(low,  _MM_SHUFFLE(2,0,2,0));
                __m128i high32 = _mm_shuffle_epi32(high, _MM_SHUFFLE(2,0,2,0));


                __m128i packed = _mm_unpacklo_epi64(low32, high32);

                // store 4 uint32
                _mm_storeu_si128((__m128i*)&part_id[i], packed);
            }

            for (; i < N; i++) {
                uint64_t h = keys[i];
                h ^= h >> 33;
                h ^= h << 21;
                h ^= h >> 7;
                part_id[i] = (uint32_t)(h & mask);
            }

            auto end = Clock::now();
            times.push_back(std::chrono::duration<double>(end - start).count());
        }

        uint64_t checksum = 0;
        for (size_t i = 0; i < N; i++) {
            checksum += part_id[i];
        }

        std::vector<size_t> count(P, 0);

        for (size_t i = 0; i < N; i++) {
            count[part_id[i]]++;
        }

        double mean_load = (double)N / P;
        size_t min_load = count[0], max_load = count[0];
        double var = 0.0;

        for (size_t c : count) {
            min_load = std::min(min_load, c);
            max_load = std::max(max_load, c);
            double d = c - mean_load;
            var += d * d;
        }

        double dist_stddev = std::sqrt(var / P);
        double skew = (double)max_load / mean_load;

        double med = median(times);
        double throughput = (double)N / med;

        std::cout << P << ","
          << med << ","
          << throughput << ","
          << skew << ","
          << dist_stddev << "\n";

if (P == 64) {
    std::cout << "Checksum: " << checksum << "\n";
}
    }

    return 0;
}