#include <cuda_runtime.h>
#include <iostream>
#include <vector>
#include <cstdint>
#include <chrono>
#include <algorithm>
#include <cmath>
#include <numeric>

using Clock = std::chrono::high_resolution_clock;


__global__
void partition_kernel(uint64_t* keys, uint32_t* part_id, uint64_t mask, size_t N) {
    size_t i = blockIdx.x * blockDim.x + threadIdx.x;

    if (i < N) {
        uint64_t h = keys[i];

        h ^= h >> 33;
        h ^= h << 21;
        h ^= h >> 7;

        part_id[i] = (uint32_t)(h & mask);
    }
}


double median(std::vector<double> v) {
    std::sort(v.begin(), v.end());
    size_t n = v.size();
    return (n % 2 == 0)
        ? 0.5 * (v[n/2 - 1] + v[n/2])
        : v[n/2];
}


int main() {

    const size_t N = 100000000;
    const int runs = 5;

    std::vector<uint64_t> keys(N);
    std::vector<uint32_t> part_id(N);

    for (size_t i = 0; i < N; i++) {
        keys[i] = i << 10;
    }

     uint64_t* d_keys;
    uint32_t* d_part;

    cudaMalloc(&d_keys, N * sizeof(uint64_t));
    cudaMalloc(&d_part, N * sizeof(uint32_t));

    int threads = 256;
    int blocks = (N + threads - 1) / threads;

    std::cout << "P,TotalTime,Throughput,Skew,StdDev,H2D,Kernel,D2H\n";

    for (uint32_t P = 8; P <= 2048; P *= 2) {

        uint64_t mask = P - 1;

        std::vector<double> h2d_times;
        std::vector<double> kernel_times;
        std::vector<double> d2h_times;

        for (int r = 0; r < runs; r++) {

            auto t1 = Clock::now();
            cudaMemcpy(d_keys, keys.data(), N * sizeof(uint64_t), cudaMemcpyHostToDevice);
            auto t2 = Clock::now();

            auto k1 = Clock::now();
            partition_kernel<<<blocks, threads>>>(d_keys, d_part, mask, N);
            cudaDeviceSynchronize();
            auto k2 = Clock::now();

            auto t3 = Clock::now();
            cudaMemcpy(part_id.data(), d_part, N * sizeof(uint32_t), cudaMemcpyDeviceToHost);
            auto t4 = Clock::now();

            h2d_times.push_back(std::chrono::duration<double>(t2 - t1).count());
            kernel_times.push_back(std::chrono::duration<double>(k2 - k1).count());
            d2h_times.push_back(std::chrono::duration<double>(t4 - t3).count());
        }

        double h2d_med = median(h2d_times);
        double kernel_med = median(kernel_times);
        double d2h_med = median(d2h_times);

        double total = h2d_med + kernel_med + d2h_med;
        double throughput = (double)N / total;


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
        std::cout << P << ","
                  << total << ","
                  << throughput << ","
                  << skew << ","
                  << dist_stddev << ","
                  << h2d_med << ","
                  << kernel_med << ","
                  << d2h_med << "\n";


        if (P == 64) {
            std::cout << "Checksum: " << checksum << "\n";
        }
    }

    cudaFree(d_keys);
    cudaFree(d_part);

    return 0;
}