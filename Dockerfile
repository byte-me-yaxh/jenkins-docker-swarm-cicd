FROM ubuntu:22.04

# Page title for this image (movies, train, dth, recharge ...). Passed with --build-arg
ARG SERVICE_TITLE="PAYTM MOVIES"
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update -y \
    && apt-get install -y --no-install-recommends apache2 \
    && rm -rf /var/lib/apt/lists/*

COPY index.html /var/www/html/
RUN sed -i "s/__SERVICE_TITLE__/${SERVICE_TITLE}/g" /var/www/html/index.html

EXPOSE 80
CMD ["/usr/sbin/apachectl", "-D", "FOREGROUND"]
