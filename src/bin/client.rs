use anyhow::Ok;
use anyhow::Result;
use clap::Parser;
use reqwest::Client;
use std::io::Write;
use std::{
    fs::File,
    time::{Duration, Instant},
};

#[derive(Parser, Debug)]
struct Args {
    /// Server address (127.0.0.1:8080)
    #[arg(short, long, default_value = "127.0.0.1:8080")]
    address: String,

    /// Number of requests
    #[arg(short, long, default_value = "1000")]
    number_of_requests: u32,

    /// Delay between requests, ms
    #[arg(short, long, default_value = "5")]
    delay: u32,

    /// Region name
    #[arg(short, long, default_value = "")]
    region_name: String,
}

#[tokio::main]
async fn main() -> Result<()> {
    let Args {
        address,
        number_of_requests,
        delay,
        region_name,
    } = Args::parse();
    let url = format!("http://{}/greet", address);
    let delay = Duration::from_millis(delay.into());
    let mut measurements = vec![];
    let client = Client::new();
    for _ in 0..number_of_requests {
        let begin = Instant::now();
        let response = client.get(&url).send().await?;
        let end = Instant::now();
        if !response.status().is_success() {
            anyhow::bail!("request is failed: {}", response.status())
        };
        let latency = end.duration_since(begin);
        measurements.push(latency);
        tokio::time::sleep(delay).await;
    }
    let mut file = File::create(format!("latency_measurements_{}.csv", region_name))?;
    writeln!(file, "latency_microseconds")?;
    for m in measurements {
        writeln!(file, "{}", m.as_micros())?;
    }
    Ok(())
}
