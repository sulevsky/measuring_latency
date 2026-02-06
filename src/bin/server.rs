use actix_web::{App, HttpResponse, HttpServer, body::BoxBody, middleware::Logger};

use anyhow::Result;
use env_logger::Env;

#[actix_web::main]
async fn main() -> Result<()> {
    env_logger::Builder::from_env(Env::default().default_filter_or("warn")).init();

    let app = move || App::new().service(greet).wrap(Logger::default());
    HttpServer::new(app).bind("0.0.0.0:8080")?.run().await?;
    Ok(())
}

#[actix_web::get("/greet")]
async fn greet() -> HttpResponse<BoxBody> {
    HttpResponse::Ok().body("Hello!".to_string())
}
