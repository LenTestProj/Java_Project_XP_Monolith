package com.example.spring_xp_monolith.config;

import java.io.IOException;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.core.userdetails.UserDetails;

import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import com.example.spring_xp_monolith.Services.JwtService;
import com.example.spring_xp_monolith.Services.Authentication.UserLookupService;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

@Component
public class JwtFilter extends OncePerRequestFilter{

    private static final Logger log = LoggerFactory.getLogger(JwtFilter.class);

    private final JwtService jwtService;

    private final UserLookupService userLookupService;

    JwtFilter(JwtService jwtService,UserLookupService userLookupService){
        this.jwtService = jwtService;
        this.userLookupService = userLookupService;
    }
    
    //gets called by request
    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain filterChain) throws IOException,ServletException{
        String authHeader = request.getHeader("Authorization");
        String token = null;
        String username = null;
        String role = null;

        try {
            if(authHeader != null && authHeader.startsWith("Bearer ")){
                token = authHeader.substring(7).trim();
                username = jwtService.extractUserName(token);
                role = jwtService.extractRole(token);
            } else if (authHeader != null) {
                log.warn("Authorization header on {} does not start with 'Bearer '", request.getRequestURI());
            }

            if(username != null && SecurityContextHolder.getContext().getAuthentication() == null){
                UserDetails userDetails = userLookupService.loadUser(username, role);

                //validate JWT
                if(jwtService.validateToken(token, userDetails)){

                    //create spring security Security Authentication
                    UsernamePasswordAuthenticationToken authentication = new UsernamePasswordAuthenticationToken(userDetails,null,userDetails.getAuthorities());

                    SecurityContextHolder.getContext().setAuthentication(authentication);
                }
            }
        } catch (Exception e) {
            // invalid/expired token or unknown user: continue unauthenticated,
            // protected routes then get a JSON 401 from JsonAuthErrorHandler
            log.warn("JWT rejected for {}: {}", request.getRequestURI(), e.toString());
            SecurityContextHolder.clearContext();
        }

        //Continue to the next filter
        filterChain.doFilter(request, response);
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        return request.getServletPath().equals("/actuator/health");
    }
}

//
// @Component
// public class JwtFilter extends OncePerRequestFilter {

//     private final JwtService jwtService;
//     private final UserLookupService userLookupService;

//     public JwtFilter(
//             JwtService jwtService,
//             UserLookupService userLookupService) {

//         this.jwtService = jwtService;
//         this.userLookupService = userLookupService;
//     }

//     @Override
//     protected void doFilterInternal(
//             HttpServletRequest request,
//             HttpServletResponse response,
//             FilterChain filterChain)
//             throws IOException, ServletException {

//         String authHeader = request.getHeader("Authorization");

//         String token = null;
//         String username = null;
//         String role = null;

//         if (authHeader != null &&
//             authHeader.startsWith("Bearer ")) {

//             token = authHeader.substring(7);

//             username = jwtService.extractUserName(token);
//             role = jwtService.extractRole(token);
//         }

//         if (username != null &&
//             SecurityContextHolder.getContext()
//                     .getAuthentication() == null) {

//             UserDetails userDetails =
//                     userLookupService.loadUser(username, role);

//             if (jwtService.validateToken(token, userDetails)) {

//                 UsernamePasswordAuthenticationToken authentication =
//                         new UsernamePasswordAuthenticationToken(
//                                 userDetails,
//                                 null,
//                                 userDetails.getAuthorities()
//                         );

//                 SecurityContextHolder.getContext()
//                         .setAuthentication(authentication);
//             }
//         }

//         filterChain.doFilter(request, response);
//     }
// }
