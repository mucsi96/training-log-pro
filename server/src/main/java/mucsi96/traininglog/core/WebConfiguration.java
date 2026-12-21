package mucsi96.traininglog.core;

import org.springframework.context.annotation.Configuration;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.method.HandlerTypePredicate;
import org.springframework.web.servlet.config.annotation.PathMatchConfigurer;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/**
 * Serves the application's REST controllers under {@link #API_PREFIX}. The
 * gateway only forwards {@code /api/**}; Actuator stays at {@code /actuator}
 * outside the prefix, so it is reachable from inside the cluster only.
 */
@Configuration
public class WebConfiguration implements WebMvcConfigurer {

  public static final String API_PREFIX = "/api";

  @Override
  public void configurePathMatch(PathMatchConfigurer configurer) {
    configurer.addPathPrefix(API_PREFIX,
        HandlerTypePredicate.forBasePackage("mucsi96.traininglog")
            .and(HandlerTypePredicate.forAnnotation(RestController.class)));
  }
}
