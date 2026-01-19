FROM node:lts-alpine3.9
EXPOSE 8080

ENV APP_HOME /app
RUN mkdir -p $APP_HOME
RUN apk add --no-cache bash
WORKDIR $APP_HOME
COPY . .
RUN npm ci --production
CMD ["bash", "startup.sh"]
