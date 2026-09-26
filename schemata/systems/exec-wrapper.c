#include <unistd.h>
#include <stdio.h>

#define STR(x) # x
#define XSTR(x) STR(x)

int
main(int argc, char **argv) {
	execv(XSTR(WRAPPED_FILE), argv);
	fprintf(stderr, "exec-wrapper(%s): ", XSTR(WRAPPED_FILE));
	perror("cannot exec");
	return 1;
}
