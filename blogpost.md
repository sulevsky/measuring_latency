# Measuring Latency: From Same Machine to the Other Side of the World 

Tags: #latency #colocation #rust 

Recently I stumbled upon a book "Latency. Reduce delay in software systems" by Pekka Enberg. One topic that caught my attention was reducing latency through colocation - placing data and computation resources close to each other. This principle applies at every scale: from CPU caches to globally distributed services with databases and CDNs. Cloud providers consistently recommend placing workload in the same region and availability zone, but how much does it actually matter?
The book compares SQLite embedded in a web service process versus PostgreSQL running in a separate process on the same machine. It's a good illustration, but somewhat niche. What I wanted to explore is the latency cost of geographic distribution - something that affects almost every production system.

A common recommendation is to place services closer to clients. But what's the actual latency cost of ignoring this advice? To find out, I ran a series of experiments on AWS infrastructure, measuring round-trip times across different distances. If you'd like to replicate this on another cloud provider or your own infrastructure, the source code is available on GitHub (TODO: link). With real numbers we can make informed decisions. If adding a new region reduces latency by X milliseconds, you can decide - "Yes, the extra cost and complexity is worth it for better user experience" or "No, X milliseconds won't matter to our users, so we don't need to change our infrastructure". Without measurements it's just guesswork.

Setup:
- Server: A minimal Rust service using the actix-web framework. It accepts HTTP requests and returns a dummy response - nothing else. Deployed on AWS in us-east-1 (N. Virginia), fixed for all experiments. 
- Client: Also written in Rust. Sends an HTTP request every 10 ms, waits for the response, and logs the round-trip time. Deployed on AWS, with region changing for each experiment. 

Experiment 1. Same Machine
Let's start with the baseline - client and server running on the same EC2 instance.
![Same Machine](<images/Same Machine.png>)
Results show tight clustering around a mean of 0.32 milliseconds. This is our floor - it's quite hard to get faster with reasonable efforts.

Experiment 2. Same Datacenter (Availability Zone)
Now we move the client further from the server, on a separate EC2 within the same availability zone. This introduces actual network communication, but stays within the same physical datacenter. 
![Same Datacenter](<images/Same Availability Zone.png>)
Latency roughly doubles compared to the same-machine baseline: mean sits at 0.60 ms. The ~0.3 ms increase from the baseline represents the cost of crossing the network boundary, even when machines are just racks apart. 

Experiment 3. Same Region (Cross-AZ)
Next, we move the client to a different availability zone within the same region (N. Virginia). AWS availability zones are physically separate datacenters, up to 60 miles (~100 km) apart, connected by dedicated high-bandwidth fiber.
![Same Region](<images/Same Region.png>)
Mean latency increases to 0.91 ms. That's roughly 50% more than same-datacenter latency. The jump is quite modest - [AWS invests heavily](https://aws.amazon.com/about-aws/global-infrastructure/regions_az/) in inter-AZ connections - but it's measurable. This is the price of high availability: deploying across AZs gives some protection against datacenter failures, but adds ~0.3 ms per hop.

Experiment 4. Cross USA (N. Virginia - N. California)
Now we make a significant jump - the client moves to us-west-1 (N. California), roughly 3,900 km away from our server in N. Virginia.
![N. Virginia - N. California](<images/N. Virginia - N. California.png>)
The latency jumps dramatically to a mean of 57.76 ms. This round-trip is about 100x slower than same-datacenter communication. This is the cost of coast-to-coast architecture.

Experiment 5. Transatlantic (N. Virginia - London)
We cross the Atlantic - the client now runs in eu-west-2 (London), approximately 5,900 km from our server.
![N. Virginia - London](<images/N. Virginia - London.png>)
Latency settles at a mean of 75.74 ms. This is about 30% higher than the coast-to-coast US measurement, roughly proportional to the 50% greater distance. For users in Europe hitting a US-based backend, every single request pays this 76 ms tax. 

Experiment 6. Across the Globe (N. Virginia - Sydney)
Our final experiment goes about as far as AWS allows - the client moves to ap-southeast-2 (Sydney), roughly 16,000 km from N. Virginia.
![N. Virginia - Sydney](<images/N. Virginia - Sydney.png>)
Mean latency reaches 197.85 ms. A sequence of just 5 dependent API calls would cost nearly a full second. For user-facing applications serving Australia from the US East Coast, this latency alone makes the experience feel sluggish.

There is a tradeoff between infrastructure complexity (and costs) and response time. Sometimes the decision is easy: if you already serve traffic globally, adding a region is incremental, or if your app processes tasks asynchronously, latency doesn't matter (e.g. async email notifications). But when the decision isn't obvious, numbers help. The difference between same-datacenter (0.6 ms) and cross-continent (58-197 ms) communication is not marginal - it's two orders of magnitude. Knowing these numbers lets you make a grounded decision: is the latency reduction worth the added cost and operational complexity for your users?