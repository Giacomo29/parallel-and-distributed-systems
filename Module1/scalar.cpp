#include <iostream>
#include <vector>
#include <random>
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
    const uint64_t seed = 42;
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

            for (size_t i = 0; i < N; i++) {
                uint64_t h = keys[i];

                // ===== HASH SCELTA =====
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