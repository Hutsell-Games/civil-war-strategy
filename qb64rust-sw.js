// Written by qb64rust. A web host that cannot send the two headers a threaded
// page needs gets them from this service worker: the page registers it and reloads once.
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", (event) => event.waitUntil(self.clients.claim()));
self.addEventListener("fetch", (event) => {
    const request = event.request;
    // A request the browser may answer only from its cache cannot be fetched again here.
    if (request.cache === "only-if-cached" && request.mode !== "same-origin") return;
    event.respondWith(
        fetch(request).then((response) => {
            // An opaque response has no headers to change.
            if (response.status === 0) return response;
            const headers = new Headers(response.headers);
            headers.set("Cross-Origin-Opener-Policy", "same-origin");
            headers.set("Cross-Origin-Embedder-Policy", "require-corp");
            headers.set("Cross-Origin-Resource-Policy", "cross-origin");
            return new Response(response.body, {
                status: response.status,
                statusText: response.statusText,
                headers,
            });
        })
    );
});
