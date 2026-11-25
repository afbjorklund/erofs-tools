# SPDX-License-Identifier: MIT

PREFIX ?= /usr/local

.PHONY: all install clean

all:
	@echo "erofs-tools: shell wrappers ready. Run 'make install'."

install:
	install -d $(DESTDIR)$(PREFIX)/bin
	install -m 755 mkerofs.sh $(DESTDIR)$(PREFIX)/bin/mkerofs
	install -m 755 unerofs.sh $(DESTDIR)$(PREFIX)/bin/unerofs

clean:
	@echo "nothing to clean"
