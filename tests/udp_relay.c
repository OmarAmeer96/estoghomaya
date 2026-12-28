// Lets computers reach a room inside the Android emulator, whose network has no way in. Every packet is passed on as it is.
//   udp_relay out 47770 5600   on the computer: takes UDP on 47770, hands it over TCP (adb forward) to the other half
//   udp_relay in 5600 47770    in the emulator: gives it to the room as UDP, from a port of its own for every player
#include <arpa/inet.h>
#include <netinet/tcp.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#define MOST 32
static struct sockaddr_in at(int port, unsigned ip) { struct sockaddr_in a = {0}; a.sin_family = AF_INET; a.sin_port = htons(port); a.sin_addr.s_addr = htonl(ip); return a; }
static int all(int fd, unsigned char *b, int n, int out) { for (int d = 0; d < n;) { int r = out ? write(fd, b + d, n - d) : read(fd, b + d, n - d); if (r <= 0) return 0; d += r; } return 1; }
static int put(int t, int who, unsigned char *b, int n) { b[0] = who; b[1] = n >> 8; b[2] = n; return all(t, b, n + 3, 1); }
int main(int c, char **v) {
	int out = c > 1 && !strcmp(v[1], "out"), from = atoi(v[2]), to = atoi(v[3]), one = 1, t, u = -1, n = 0;
	static unsigned char b[70000];
	struct sockaddr_in a, who[MOST]; int in[MOST]; memset(in, -1, sizeof in);
	if (out) {
		u = socket(AF_INET, SOCK_DGRAM, 0); a = at(from, INADDR_ANY); if (bind(u, (void *)&a, sizeof a)) { perror("bind"); return 1; }
		t = socket(AF_INET, SOCK_STREAM, 0); a = at(to, INADDR_LOOPBACK); if (connect(t, (void *)&a, sizeof a)) { perror("connect"); return 1; }
	} else {
		int l = socket(AF_INET, SOCK_STREAM, 0); setsockopt(l, SOL_SOCKET, SO_REUSEADDR, &one, sizeof one);
		a = at(from, INADDR_LOOPBACK); if (bind(l, (void *)&a, sizeof a) || listen(l, 1)) { perror("listen"); return 1; }
		t = accept(l, 0, 0);
	}
	setsockopt(t, IPPROTO_TCP, TCP_NODELAY, &one, sizeof one); puts("connected"); fflush(stdout);
	for (;;) {
		struct pollfd p[MOST + 2]; p[0].fd = t; p[1].fd = u; for (int i = 0; i < MOST; i++) p[i + 2].fd = in[i];
		for (int i = 0; i < MOST + 2; i++) { p[i].events = POLLIN; p[i].revents = 0; }
		poll(p, MOST + 2, -1);
		if (p[0].revents) {
			unsigned char h[3]; if (!all(t, h, 3, 0)) return 0; int w = h[0] % MOST, s = h[1] << 8 | h[2]; if (!all(t, b, s, 0)) return 0;
			if (out) sendto(u, b, s, 0, (void *)&who[w], sizeof who[w]);
			else {
				if (in[w] < 0) { in[w] = socket(AF_INET, SOCK_DGRAM, 0); a = at(to, INADDR_LOOPBACK); connect(in[w], (void *)&a, sizeof a); printf("player %d\n", w); fflush(stdout); }
				send(in[w], b, s, 0);
			}
		}
		if (p[1].revents) {
			socklen_t s = sizeof a; int r = recvfrom(u, b + 3, 65000, 0, (void *)&a, &s), w = 0;
			if (r >= 0) { while (w < n && (who[w].sin_port != a.sin_port || who[w].sin_addr.s_addr != a.sin_addr.s_addr)) w++; if (w == n && n < MOST) { who[n++] = a; printf("player %d\n", w); fflush(stdout); } if (w < n && !put(t, w, b, r)) return 0; }
		}
		for (int i = 0; i < MOST; i++) if (p[i + 2].revents) { int r = recv(in[i], b + 3, 65000, 0); if (r >= 0 && !put(t, i, b, r)) return 0; }
	}
}
