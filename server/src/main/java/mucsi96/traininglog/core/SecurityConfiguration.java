package mucsi96.traininglog.core;

import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.stream.Stream;
import jakarta.servlet.DispatcherType;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.config.ObjectPostProcessor;
import org.springframework.core.annotation.Order;
import org.springframework.core.convert.converter.Converter;

import org.springframework.security.authentication.AbstractAuthenticationToken;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.security.oauth2.server.resource.authentication.JwtGrantedAuthoritiesConverter;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.csrf.CookieCsrfTokenRepository;
import org.springframework.security.web.csrf.CsrfFilter;

@Configuration
@EnableMethodSecurity(prePostEnabled = true)
public class SecurityConfiguration {

    @Bean
    @Order(3)
    SecurityFilterChain koReaderSyncFilterChain(HttpSecurity http) throws Exception {
        http.securityMatcher("/api/reading/koreader-sync", "/api/device/books/**");
        http.csrf(csrf -> csrf.disable());
        http.authorizeHttpRequests(requests -> requests.anyRequest().permitAll());

        return http.build();
    }

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http,
            @Value("${app.csrf.cookie-name:__Host-XSRF-TOKEN}") String cookieName,
            @Value("${app.csrf.secure:true}") boolean secure) throws Exception {
        var csrfTokens = CookieCsrfTokenRepository.withHttpOnlyFalse();
        csrfTokens.setCookieName(cookieName);
        csrfTokens.setCookieCustomizer(cookie -> cookie.path("/").secure(secure).sameSite("Lax"));
        http.csrf(csrf -> {
            csrf.spa().csrfTokenRepository(csrfTokens);
            csrf.addObjectPostProcessor(new ObjectPostProcessor<CsrfFilter>() {
                @Override
                public <O extends CsrfFilter> O postProcess(O filter) {
                    // The gateway derives bearer credentials from a browser cookie.
                    filter.setRequireCsrfProtectionMatcher(CsrfFilter.DEFAULT_CSRF_MATCHER);
                    return filter;
                }
            });
        });
        http.oauth2ResourceServer(oauth2 -> oauth2
                .jwt(jwt -> jwt.jwtAuthenticationConverter(jwtAuthenticationConverter())));

        http.authorizeHttpRequests(requests -> requests
                .dispatcherTypeMatchers(DispatcherType.ERROR).permitAll()
                .requestMatchers(
                        "/actuator/**",
                        "/api/strava/authorize",
                        "/api/withings/authorize")
                .permitAll()
                .anyRequest().hasAuthority("SCOPE_api-access"));

        return http.build();
    }

    private Converter<Jwt, AbstractAuthenticationToken> jwtAuthenticationConverter() {
        JwtGrantedAuthoritiesConverter scopeConverter = new JwtGrantedAuthoritiesConverter();

        return jwt -> {
            List<GrantedAuthority> authorities = Stream.concat(
                    scopeConverter.convert(jwt).stream(),
                    Optional.ofNullable(jwt.getClaimAsStringList("roles"))
                            .stream()
                            .flatMap(Collection::stream)
                            .map(role -> (GrantedAuthority) new SimpleGrantedAuthority("APPROLE_" + role)))
                    .toList();
            return new JwtAuthenticationToken(jwt, authorities, jwt.getClaimAsString("oid"));
        };
    }
}
