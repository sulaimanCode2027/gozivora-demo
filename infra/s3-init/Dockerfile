# One-shot job: creates the buckets, sets CORS, then exits.
FROM amazon/aws-cli:2.36.50
COPY init-buckets.sh /opt/gozivora/init-buckets.sh
ENTRYPOINT ["/bin/sh", "/opt/gozivora/init-buckets.sh"]
