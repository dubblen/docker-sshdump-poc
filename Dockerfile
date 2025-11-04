FROM lscr.io/linuxserver/openssh-server:latest

ENV PUID=1000
ENV PGID=1000
ENV TZ=Europe/Prague
ENV PASSWORD_ACCESS=true
ENV USER_PASSWORD=haxagon
ENV USER_NAME=haxagon

RUN apk add tcpdump docker-cli

RUN mkdir -p /etc/services.d/container_name
RUN cat <<'EOF' > /etc/services.d/container_name/run
#!/usr/bin/with-contenv bash
if [ -n "$CONTAINER_NAME" ]; then
  echo "$CONTAINER_NAME" > /etc/container_name
fi
EOF

RUN chmod +x /etc/services.d/container_name/run

RUN mv /usr/bin/tcpdump /usr/bin/tcpdump-original

RUN echo 'sudo /usr/bin/nsenter --net=/host_proc/\$(sudo /usr/bin/docker inspect -f \"{{.State.Pid}}\" \$(cat /etc/container_name))/ns/net -- sudo /usr/bin/tcpdump-original'

RUN cat <<'EOF' > /usr/bin/tcpdump
#!/usr/bin/with-contenv bash
CONTAINER_NAME=$(cat /etc/container_name)
CONTAINER_PID=$(sudo /usr/bin/docker inspect -f "{{.State.Pid}}" $CONTAINER_NAME)
sudo /usr/bin/nsenter --net=/host_proc/$CONTAINER_PID/ns/net -- sudo /usr/bin/tcpdump-original "$@"
EOF

RUN chmod +x /usr/bin/tcpdump

RUN echo "%users ALL=(ALL) NOPASSWD: /usr/bin/docker inspect -f {{.State.Pid}} *" >> /etc/sudoers
RUN echo "%users ALL=(ALL) NOPASSWD: /usr/bin/nsenter --net=/host_proc/*/ns/net -- sudo /usr/bin/tcpdump-original *" >> /etc/sudoers


