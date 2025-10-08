FROM devopsedu/webapp

WORKDIR /var/www/html/

COPY . .
# Expose the port (typically 80 for web servers)
EXPOSE 80
