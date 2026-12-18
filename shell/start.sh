#!/bin/bash

if  [ -n "$TIMEZONE" ]
then
    cp /usr/share/zoneinfo/$TIMEZONE /etc/localtime
    echo $TIMEZONE >/etc/timezone
fi

if [ -f "$BEFORE_START_SHELL" ]
then
    /bin/bash $BEFORE_START_SHELL
fi

service php8.4-fpm   start > /dev/null &
service nginx        start > /dev/null &
service mariadb      start > /dev/null &
service redis-server start > /dev/null &
service beanstalkd   start > /dev/null &
service supervisor   start > /dev/null &

wait

if [ -f "$AFTER_START_SHELL" ]
then
    /bin/bash $AFTER_START_SHELL
fi

# 提示词里用 ${HTTP_PORT} 占位宿主机映射 nginx 80 的端口（run 脚本通过 -e HTTP_PORT=... 传入），
# 这里替换成实际值：容器内访问自己始终是 80，容器外浏览器（cda）走宿主机的映射端口。
# 没传或不是数字时按默认 80 处理，避免提示词里出现非法地址
HTTP_PORT=${HTTP_PORT:-80}
case $HTTP_PORT in
    ''|*[!0-9]*) HTTP_PORT=80 ;;
esac

sed "s/\${HTTP_PORT}/$HTTP_PORT/g" /root/.append_system_prompt.md > /tmp/append_system_prompt.md

socat TCP-LISTEN:3425,fork,reuseaddr TCP:host.docker.internal:3425 >>/tmp/socat-3425.log 2>&1 &

tmuxinator init
