CFLAGS = -std=gnu17 -Wall -Wextra

db: $(wildcard *.c *.h)
	$(CC) $(CFLAGS) $(wildcard *.c) -o $@

test: db
	rspec

clean:
	rm -f db

.PHONY: test clean
