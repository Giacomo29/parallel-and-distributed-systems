CXX = g++
CXXFLAGS = -O3 -std=c++17 -pthread -march=native

SEQ = hashjoin_seq
PAR = hashjoin_parallel

all: $(SEQ) $(PAR)

$(SEQ): hashjoin_seq.cpp
	$(CXX) $(CXXFLAGS) hashjoin_seq.cpp -o $(SEQ)

$(PAR): hashjoin_parallel.cpp
	$(CXX) $(CXXFLAGS) hashjoin_parallel.cpp -o $(PAR)

clean:
	rm -f $(SEQ) $(PAR)

run-small:
	./$(PAR) -nr 50 -ns 60 -seed 42 -max-key 20 -p 4 -t 4

run-large:
	./$(PAR) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 256 -t 40

compare:
	./$(SEQ) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 256
	./$(PAR) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 256 -t 40

check-small:
	@echo "Small input correctness check (naive verifier)"
	./$(PAR) -nr 50 -ns 60 -seed 42 -max-key 20 -p 4 -t 4

check-large:
	@echo "Sequential reference"
	./$(SEQ) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 256
	@echo ""
	@echo "Parallel version"
	./$(PAR) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 256 -t 40

scaling:
	@echo "Strong scalability test"
	./$(PAR) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 256 -t 1
	./$(PAR) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 256 -t 4
	./$(PAR) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 256 -t 8
	./$(PAR) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 256 -t 16
	./$(PAR) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 256 -t 20
	./$(PAR) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 256 -t 40


partitions:
	@echo "Impact of number of partitions"
	./$(PAR) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 64  -t 20
	./$(PAR) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 128 -t 20
	./$(PAR) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 256 -t 20
	./$(PAR) -nr 10000000 -ns 10000000 -seed 42 -max-key 1000000 -p 512 -t 20