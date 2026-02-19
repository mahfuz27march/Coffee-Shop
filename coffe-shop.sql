-- Table create-----------

drop table if exists city
create table city(
	city_id int primary key,
	city_name varchar(15),
	population bigint,
	estimated_rent float,
	city_rank int
);

drop table if exists customers
create table customers(
	customer_id int primary key,
	customer_name varchar(25),
	city_id int,
	constraint fk_city foreign key(city_id) references city(city_id)
);

drop table if exists products
create table products(
	product_id int primary key,
	product_name varchar(35),
	price float
);

drop table if exists sales
create table sales(
	sale_id int primary key,
	sale_date date,
	product_id int,
	customer_id int,
	total float,
	rating int,
	constraint fk_products foreign key(product_id) references products(product_id),
	constraint fk_customers foreign key(customer_id) references customers(customer_id)
);
-----------------------------------------------------------
-- Data upload----------
-----------------------------------------------------------
--	Problem Analysis-----------
/*Q.1 Coffee Consumers Count
How many people in each city are estimated to consume coffee, given that 25% of 
the population does?
*/
select 
	city_name,
	round((population * 0.25)/1000000,2) as estimated_consume_in_million
from city
order by 2 desc
/*
Q.2
Total Revenue from Coffee Sales
What is the total revenue generated from coffee sales across all cities in the 
last quarter of 2023?
*/

select * from sales
select 
	
	--sale_date,
	--extract(year from sale_date) as year,
	--extract(quarter from sale_date) as quarter,
	sum(total)
from sales	
where extract(year from sale_date)='2023'
and extract(quarter from sale_date)='4'
------each city
select 
	ci.city_name,
	sum(s.total)
from sales s
join customers c on c.customer_id=s.customer_id
join city ci on ci.city_id=c.city_id
	where extract(year from s.sale_date)='2023'
	and extract(quarter from s.sale_date)='4'
group by 1 
order by 2 desc

/*
 Q.3 Sales Count for Each Product
 How many units of each coffee product have been sold? also in each city
*/
select 
	p.product_name,
	ci.city_name,
	count(s.sale_id) as total_sale,
	sum(s.total)as total_price
from products p
	left join sales s on p.product_id=s.product_id 
	join customers c on c.customer_id=s.customer_id
	join city ci on ci.city_id=c.city_id
	group by 1,2
	order by 4 desc
------------------------------------------------------------	
/*
Q.4 Average Sales Amount per City
What is the average sales amount per customer in each city?
city abd total sale
no cx in each these city
*/

select * from city
select 
	ci.city_name,
	sum(s.total) as total_revenue,
	count(distinct c.customer_id) as total_cx_per_city,
	round(sum(s.total)::numeric/count(distinct c.customer_id)::numeric,2)as avg_sale_per_cx
from sales s
	join customers c on c.customer_id=s.customer_id
	join city ci on c.city_id=ci.city_id
group by 1
order by 4 desc
-----------------------------------------------------------------
/*
 Q.5 City Population and Coffee Consumers (25%)
Provide a list of cities along with their populations and estimated coffee consumers.
return city_name, total current cx, estimated coffee consumers (25%)
*/
with consumer_number
as(
	select 
		city_name,
		round((population*0.25)/1000000,2) as coffe_consumer
	from city
	),
	customer_number
as(	
	select 
		ci.city_name,
		count(distinct c.customer_id) as current_customer
	from sales s
	join customers c on c.customer_id=s.customer_id
	join city ci on c.city_id=ci.city_id
	group by 1
	)
select 
	cn.city_name,
	cn.coffe_consumer,
	cx.current_customer
from consumer_number cn
join customer_number cx on cn.city_name=cx.city_name
---------------------------------------------------------------
/*
 Q6 Top Selling Products by City
What are the top 3 selling products in each city based on sales volume?
*/
select * from		
		(select 
			ci.city_name,
			p.product_name,
			count(s.sale_id) as sale_volume,
			dense_rank() over(partition by ci.city_name order by count(s.sale_id) desc)as rank
		from sales s
		join products p on s.product_id=p.product_id
		join customers c on s.customer_id=c.customer_id
		join city ci on c.city_id=ci.city_id
		group by 1,2
		--order by 3 desc
		) as t1
where rank <=3		
---------------------------------------------------------------
/*
Q.7 Customer Segmentation by City
How many unique customers are there in each city who have purchased coffee products?
*/
select 
	ci.city_name,
	count(distinct c.customer_id) as unique_customer
from sales s
join customers c on c.customer_id=s.customer_id
join city ci on c.city_id=ci.city_id
join products p on p.product_id=s.product_id
where p.product_id between 1 and 14
group by 1
------------------------------------------------------------------
/*
 Q.8 Average Sale vs Rent
Find each city and their average sale per customer and avg rent per customer
Conclusions
*/
	with c_t
	as(
	select 
		ci.city_name,
		count(distinct c.customer_id) as unique_customer,
		sum(s.total) as total_revenue,
		round(sum(s.total)::numeric/count(distinct c.customer_id)::numeric,2) as avg_sale_cx
	from sales s
	join customers c on s.customer_id=c.customer_id
	join city ci on c.city_id=ci.city_id
	group by 1
	order by 3
	)
select 
	cs.city_name,
	round(cs.estimated_rent::numeric/ct.unique_customer::numeric,2) as avg_rent_cx,
	ct.avg_sale_cx
from city cs
join c_t ct on ct.city_name=cs.city_name
order by 3 desc
-------------------------------------------------------------
/*
Q.9 Monthly Sales Growth
Sales growth rate: Calculate the percentage growth (or decline) in sales over 
different time periods (monthly)
by each city
*/
with monthly_sale
as(
	select 
		ci.city_name,
		extract(year from s.sale_date) as year,
		extract(month from s.sale_date) as month,
		sum(s.total) as total_sale
	from sales s
	join customers c on s.customer_id=c.customer_id
	join city ci on c.city_id=ci.city_id
	group by 1,2,3
	order by 1,2,3
	),
	growth_ratio
	as(
	select 
		city_name,
		month,
		year,
		total_sale as current_sale,
		lag(total_sale,1) over(partition by city_name order by year,month) as last_month_sale
	from monthly_sale	
	)
select 
	city_name,
	month,
	year,
	current_sale,
	last_month_sale,
	round((current_sale-last_month_sale)::numeric/last_month_sale::numeric *100,2)as growth_ration
from growth_ratio
where last_month_sale is not null
---------------------------------------------------------------------
--------------------------End----------------------------------------