#version 440 core

out vec4 FragColor;

uvec3 pcg3d(uvec3 v) {
    v = v * 1664525u + 1013904223u;
    v.x += v.y * v.z;
    v.y += v.z * v.x;
    v.z += v.x * v.y;
    v ^= v >> 16u;
    v.x += v.y * v.z;
    v.y += v.z * v.x;
    v.z += v.x * v.y;
    return v;
}

void main() {
    // Size of each colored square in screen pixels (try 16.0, 32.0, or 64.0)
    float blockSize = 32.0;

    // Group pixels into grid cells so every pixel in the same square gets the same seed
    uvec2 cell = uvec2(floor(gl_FragCoord.xy / blockSize));

    uvec3 h = pcg3d(uvec3(cell, 0u));
    vec3 color = vec3(h) * (1.0 / float(0xffffffffu));

    FragColor = vec4(color, 1.0);
}
