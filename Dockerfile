FROM python:3.15.2-alpine AS builder

WORKDIR /app

COPY Pipfile Pipfile.lock ./

RUN pip install --no-cache-dir pipenv && pipenv install --deploy --system

FROM python:3.15.2-alpine

WORKDIR /app

COPY --from=builder /usr/local/lib/python3.15/site-packages /usr/local/lib/python3.15/site-packages
COPY --from=builder /usr/local/bin /usr/local/bin

COPY httpbin httpbin

RUN addgroup -g 1000 -S httpbin && \
    adduser -u 1000 -S -G httpbin -H -s /sbin/nologin httpbin && \
    chown -R httpbin:httpbin /app

USER httpbin

ENV HOME=/tmp

EXPOSE 8080

CMD ["gunicorn", "--no-control-socket","-b", "0.0.0.0:8080", "-k", "gevent", "httpbin:app"]
