package com.gozivora.api;

import java.io.IOException;
import java.net.URI;
import java.time.Duration;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;
import software.amazon.awssdk.auth.credentials.AwsBasicCredentials;
import software.amazon.awssdk.auth.credentials.StaticCredentialsProvider;
import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.regions.Region;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.S3Configuration;
import software.amazon.awssdk.services.s3.presigner.S3Presigner;

/** Private bucket: uploads go over the internal network, browsers get a link that expires. */
@Service
public class PhotoStorage {
    private final S3Client s3;
    private final S3Presigner presigner;
    private final String bucket;

    PhotoStorage(@Value("${app.s3.endpoint}") URI endpoint, @Value("${app.s3.public-endpoint}") URI publicEndpoint,
                 @Value("${app.s3.access-key}") String key, @Value("${app.s3.secret-key}") String secret,
                 @Value("${app.s3.bucket}") String bucket) {
        var credentials = StaticCredentialsProvider.create(AwsBasicCredentials.create(key, secret));
        this.bucket = bucket;
        this.s3 = S3Client.builder().endpointOverride(endpoint).region(Region.US_EAST_1)
            .credentialsProvider(credentials).forcePathStyle(true).build();
        this.presigner = S3Presigner.builder().endpointOverride(publicEndpoint).region(Region.US_EAST_1)
            .credentialsProvider(credentials)
            .serviceConfiguration(S3Configuration.builder().pathStyleAccessEnabled(true).build()).build();
    }

    void upload(String key, MultipartFile file) throws IOException {
        s3.putObject(r -> r.bucket(bucket).key(key).contentType(file.getContentType()),
            RequestBody.fromInputStream(file.getInputStream(), file.getSize()));
    }

    String temporaryUrl(String key) {
        return presigner.presignGetObject(p -> p.signatureDuration(Duration.ofMinutes(10))
            .getObjectRequest(g -> g.bucket(bucket).key(key))).url().toString();
    }
}
