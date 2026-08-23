#   'Confusion', a MDL intepreter
#   Copyright 2009 Matthew T. Russotto
#
#   This program is free software: you can redistribute it and/or modify
#   it under the terms of the GNU General Public License as published by
#   the Free Software Foundation, either version 3 of the License, or
#   (at your option) any later version.
#
#   This program is distributed in the hope that it will be useful,
#   but WITHOUT ANY WARRANTY; without even the implied warranty of
#   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#   GNU General Public License for more details.
#
#   You should have received a copy of the GNU General Public License
#   along with this program.  If not, see <http://www.gnu.org/licenses/>.

CDEBUGFLAGS = -g -DGC_DEBUG

# Detect operating system
UNAME_S := $(shell uname -s)

# Try pkg-config first, then fall back to common package manager paths
# This uses shell commands to detect the best path configuration
GC_CFLAGS := $(shell pkg-config --cflags bdw-gc 2>/dev/null || pkg-config --cflags gc 2>/dev/null || \
  (test -d /opt/homebrew/include/gc && echo "-I/opt/homebrew/include") || \
  (test -d /usr/local/include/gc && echo "-I/usr/local/include") || \
  echo "")

GC_LIBS := $(shell \
  (pkg-config --libs bdw-gc 2>/dev/null && echo "-lgccpp") || \
  (pkg-config --libs gc 2>/dev/null && echo "-lgccpp") || \
  (test -d /opt/homebrew/include/gc && echo "-L/opt/homebrew/lib -lgc -lgccpp") || \
  (test -d /usr/local/include/gc && echo "-L/usr/local/lib -lgc -lgccpp") || \
  echo "-lgc -lgccpp")

# Check if GC library is available on Linux
ifeq ($(UNAME_S),Linux)
  GC_CHECK := $(shell pkg-config --exists bdw-gc 2>/dev/null && echo "found" || \
    pkg-config --exists gc 2>/dev/null && echo "found" || \
    test -f /usr/include/gc/gc.h && echo "found" || \
    echo "")
  ifeq ($(GC_CHECK),)
    $(error Boehm GC library not found. Please install it with: sudo apt-get install libgc-dev)
  endif
endif

COPTFLAGS = -O2 $(GC_CFLAGS)
CWARNFLAGS =  -Wall -Wno-switch -Wno-unused-but-set-variable
LIBS = $(GC_LIBS)
CFLAGS = $(CDEBUGFLAGS) $(COPTFLAGS) $(CWARNFLAGS)
CXXFLAGS = $(CDEBUGFLAGS) $(COPTFLAGS) $(CWARNFLAGS)

PERL = perl

OBJDIR ?= _obj
PROGRAM = $(OBJDIR)/mdli

TMPSRCS = mdl_builtins.cpp mdl_builtin_types.cpp mdl_builtin_types.h mdl_builtins.h copying.c

CXXSRCS = macros.cpp mdli.cpp mdl_builtins.cpp mdl_builtin_types.cpp mdl_read.cpp mdl_output.cpp mdl_binary_io.cpp mdl_decl.cpp mdl_assoc.cpp

CSRCS = mdl_strbuf.c copying.c

OBJS = $(addprefix $(OBJDIR)/,$(CXXSRCS:.cpp=.o) $(CSRCS:.c=.o))

$(PROGRAM): $(OBJS)
	$(CXX) $(CXXFLAGS) -o $@ $^ $(LIBS)

$(OBJDIR)/%.o: %.cpp
	@mkdir -p $(OBJDIR)
	$(CXX) $(CXXFLAGS) -c -o $@ $<

$(OBJDIR)/%.o: %.c
	@mkdir -p $(OBJDIR)
	$(CC) $(CFLAGS) -c -o $@ $<

copying.c: COPYING
	awk 'BEGIN { print "const char copying [] = " } /END OF TERMS AND CONDITIONS/ { nextfile } { gsub("\"", "\\\"", $$0); print "\"" $$0 "\\n\""  } END { print ";" }'  < COPYING > copying.c

$(OBJDIR)/mdl_builtins.o: mdl_builtins.h

mdl_builtins.cpp: macros.cpp
	$(PERL) find_builtins.pl $(@:.cpp=.h) < $< > $@	

$(OBJDIR)/mdl_builtin_types.o: mdl_builtin_types.h
mdl_builtin_types.h: mdl_builtin_types.cpp ;
mdl_builtins.h: mdl_builtins.cpp ;

mdl_builtin_types.cpp: macros.hpp mdl_builtins.h
	$(PERL) make_types.pl $(@:.cpp=.h) < $< > $@	

$(OBJDIR)/macros.o: mdl_builtin_types.h mdl_builtins.h mdl_internal_defs.h
$(OBJDIR)/mdl_output.o: mdl_builtin_types.h mdl_builtins.h mdl_internal_defs.h
$(OBJDIR)/mdl_read.o: mdl_builtin_types.h mdl_builtins.h mdl_internal_defs.h
$(OBJDIR)/mdl_binary_io.o: mdl_builtin_types.h mdl_builtins.h mdl_internal_defs.h

clean: 
	rm -rf $(OBJDIR)
	rm -f *.o mdli *~

extraclean: clean
	rm -f $(TMPSRCS)

.DEFAULT_GOAL := $(PROGRAM)

.PHONY: clean extraclean
