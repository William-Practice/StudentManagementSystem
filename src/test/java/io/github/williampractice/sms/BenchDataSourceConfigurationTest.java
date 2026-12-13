package io.github.williampractice.sms;

import static org.assertj.core.api.Assertions.assertThat;

import javax.sql.DataSource;

import com.zaxxer.hikari.HikariDataSource;
import org.junit.jupiter.api.Test;
import org.springframework.boot.WebApplicationType;
import org.springframework.boot.builder.SpringApplicationBuilder;
import org.springframework.context.ConfigurableApplicationContext;
import org.springframework.core.env.Environment;

class BenchDataSourceConfigurationTest {

    @Test
    void poolParametersShouldBeBoundFromProfile() {
        try (ConfigurableApplicationContext context = new SpringApplicationBuilder(DemoStuApplication.class)
                .web(WebApplicationType.NONE)
                .profiles("bench")
                .run("--spring.main.banner-mode=off")) {

            DataSource dataSource = context.getBean(DataSource.class);
            Environment env = context.getEnvironment();

            // 期望值来自配置本身，而非写死的数字：断言「绑定」这件事，不断言「等于 40」
            int declaredMax = Integer.parseInt(
                    env.getRequiredProperty("spring.datasource.hikari.maximum-pool-size"));
            int declaredMinIdle = Integer.parseInt(
                    env.getRequiredProperty("spring.datasource.hikari.minimum-idle"));

            assertThat(dataSource).isInstanceOf(HikariDataSource.class);
            HikariDataSource hikari = (HikariDataSource) dataSource;

            assertThat(hikari.getMaximumPoolSize()).isEqualTo(declaredMax);
            assertThat(hikari.getMinimumIdle()).isEqualTo(declaredMinIdle);
        }
    }
}
