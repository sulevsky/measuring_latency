server:
    cargo run --bin server

test:
    cargo check
    cargo test
    cargo clippy

format:
    cargo fmt

server-ip:=""
client-ip:=""

copy-server:
    scp -i ~/.ssh/dev-aws -r ./Cargo.toml ubuntu@{{server-ip}}:/home/ubuntu/
    scp -i ~/.ssh/dev-aws -r ./src ubuntu@{{server-ip}}:/home/ubuntu/       
copy-client:
    scp -i ~/.ssh/dev-aws -r ./Cargo.toml ubuntu@{{client-ip}}:/home/ubuntu/
    scp -i ~/.ssh/dev-aws -r ./src ubuntu@{{client-ip}}:/home/ubuntu/       


alias t := test
alias f := format

copy-measumrement FILE:
    scp -i ~/.ssh/dev-aws -r ubuntu@{{client-ip}}:/home/ubuntu/{{FILE}} .
