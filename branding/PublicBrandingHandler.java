package de.willuhn.jameica.webadmin.server;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import javax.servlet.ServletException;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import org.eclipse.jetty.server.Handler;
import org.eclipse.jetty.server.Request;
import org.eclipse.jetty.server.handler.HandlerWrapper;

final class PublicBrandingHandler extends HandlerWrapper {
    private static final Path ASSETS = Path.of("/usr/local/share/hibiscus-branding");

    PublicBrandingHandler(Handler application) {
        setHandler(application);
    }

    @Override
    public void handle(String target, Request baseRequest, HttpServletRequest request,
                       HttpServletResponse response) throws IOException, ServletException {
        boolean head = "HEAD".equals(request.getMethod());
        if (head || "GET".equals(request.getMethod())) {
            switch (request.getRequestURI()) {
                case "/":
                    serve("index.html", "text/html;charset=UTF-8", head, baseRequest, response);
                    return;
                case "/favicon.png":
                case "/webadmin/favicon.png":
                    serve("favicon.png", "image/png", head, baseRequest, response);
                    return;
            }
        }
        super.handle(target, baseRequest, request, response);
    }

    private void serve(String name, String contentType, boolean head, Request request,
                       HttpServletResponse response) throws IOException {
        Path asset = ASSETS.resolve(name);
        request.setHandled(true);
        response.setContentType(contentType);
        response.setContentLengthLong(Files.size(asset));
        if (!head) {
            Files.copy(asset, response.getOutputStream());
        }
    }
}
