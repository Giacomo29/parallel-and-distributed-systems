# Module 2 – Parallel Partitioned Hash Join with Duplicates

Author: Giacomo Torbidoni  
Student ID: 615904

## Project Description

This project implements a parallel version of a **Partitioned Hash Join with Duplicates** using C++ threads.

Given two input relations `R` and `S`, the program counts all matching pairs such that:

`R.key == S.key`

If a key appears multiple times, multiplicities are correctly handled.

The implementation preserves the structure of the sequential reference algorithm:

    1. Input generation  
    2. Partitioning of `R` and `S`  
    3. Local join on each partition  
    4. Reduction of partial results

The final parallel version includes:

- Parallel histogram computation
- Parallel scatter phase
- Parallel join phase
- Robin Hood hash table for faster local joins

---

# Files Included

- `hashjoin_seq.cpp` → sequential baseline version
- `hashjoin_parallel.cpp` → final optimized parallel version
- `robin_hood.h` → hash table header library
- `Makefile`
- `report.pdf`

---

# Compilation

Run:

```bash
make
```


This builds:
- hashjoin_seq
- hashjoin_parallel


# Basic Usage

## Sequential

```bash
./hashjoin_seq -nr NR -ns NS -seed SEED -max-key K -p P
```

## Parallel

```bash
./hashjoin_parallel -nr NR -ns NS -seed SEED -max-key K -p P -t THREADS
```

If -t is omitted, the program automatically uses available hardware threads.


# Parameters
	-	-nr : number of records in relation R
	-	-ns : number of records in relation S
	-	-seed : deterministic random seed
	-	-max-key : generated keys are in [0,max-key)
	-	-p : number of partitions (power of two)
	-	-t : number of worker threads (parallel version only)


# Example Runs

## Small correctness test

```bash
make run-small
```
Equivalent to:

```bash
./hashjoin_parallel -nr 50 -ns 60 -seed 42 -max-key 20 -p 4 -t 4
```

## Large benchmark

```bash
make run-large
```
Equivalent to:

```bash
./hashjoin_parallel -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 256 -t 40
```

## Sequential vs Parallel comparison

```bash
make compare
```

# Correctness Checks

## Small inputs

Run:

```bash
make check-small
```

The program automatically compares the parallel result with a naive quadratic join.

The following values must match:
-	join_count
-	naive_join_count
-	checksum1
-	naive_checksum1
-	checksum2
-	naive_checksum2

## Large inputs

Run:

```bash
make check-large
```

This executes both sequential and parallel implementations with identical parameters.

The following output values must be identical:
- join_count
- checksum1
- checksum2


# Performance Tests

## Strong scalability

```bash
make scaling
```

Runs the parallel implementation with different thread counts.


```bash
make partitions
```

Runs the program with different numbers of partitions.


# Clean

```bash
make clean
```