CXX = g++
CXXFLAGS = -Wall -Wextra -std=c++17

.PHONY: all clean

all: main

main: src/main.cpp
	$(CXX) $(CXXFLAGS) src/main.cpp -o main

clean:
	rm -f main