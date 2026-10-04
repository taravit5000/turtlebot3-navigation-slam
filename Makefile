
CXX = g++
CXXFLAGS = -Wall -Wextra -std=c++17 -Iinclude

.PHONY: all clean

all: main

main: src/main.cpp src/Trigonometry.cpp include/Trigonometry.h
	$(CXX) $(CXXFLAGS) src/main.cpp src/Trigonometry.cpp -o main

clean:
	rm -f main