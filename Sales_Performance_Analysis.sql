---=====================================================================
--SALES PERFORMANCE ANALYSIS USING POSTGRESQL
--Dataset: Collectible Vehicle Retail Sales
--=====================================================================

------CONTENTS------
/*
I.  DATA PREPARATION 
II. DATA CLEANING 
II. DATA ANALYSIS
	1. SECTION 1 BUSINESS OVERVIEW
	2. SECTION 2 TIME ANALYSIS
	3. SECTION 3 PRODUCT PERFORMANCE
	4. SECTION 4 CUSTOMER ANALYSIS AND SALES PERFORMANCE
	5. SECTION 5 GEOGRAPHICAL PERFORMANCE
COMBINE WITH THE README AND THE REPORT ATTACHED
*/

--- Creating the table columns for Sales data, i.e., Data Preparation ---

create table sales.sales_data
(
order_number int not null,
quantity_ordered int not null,
price_each numeric(10,2) not null,
order_line_number int not null,
sales numeric(10,2) not null,
order_date timestamp not null,
status varchar(20),
qtr_id int,
month_id int,
year_id int,
product_line varchar(50),
msrp int,
product_code varchar(20),
customer_name varchar(100),
phone varchar(30),
address_line_1 varchar(100),
address_line_2 varchar(100),
city varchar(50),
state varchar(50),
postal_code varchar(20),
country varchar(50),
territory varchar(50),
contact_last_name varchar(50),
contact_first_name varchar(50),
deal_size varchar(20)
);

/* Copying the data onto the created table sales_data */
copy sales.sales_data
from 'D:/Study/Placement prep/SQL/Practice/sales_data_sample.csv'
delimiter ','
csv header
null 'null'
encoding 'WIN1252';

show search_path

set search_path to sales

/*checking*/
select count(*)
from sales.sales_data

select *
from sales_data
limit 10

-- Data Cleaning --

-- 1. Create a duplicate table to not tamper with the raw data --

create table sales_data_staging
(like sales_data);

insert into sales_data_staging
select * 
from sales_data

select * from sales_data_staging
limit 5

--2. Duplicates --

select order_number, order_line_number, count(*) as duplicate_count
from sales_data_staging
group by order_number, order_line_number
having count(*) > 1;

/* These two commands below help us to know whether there are any duplicates or not. 
We have 2 keys here to link the data; this is because only the order number may not be unique as 
an order may have multiple products.
Thus, we need to pair it with order_line_number in order to check for duplicates */ 

select count(*)
from sales_data_staging

select count(distinct(order_number, order_line_number))
from sales_data_staging

/* since these 2 commands give the same count, there are no duplicates in our data */ 

-- 2. Standardisation of data --

/* Trimming the data (removing unnecessary blanks before and after) */

/*check whether there are any entries with non-trimmed names/entries */

select distinct customer_name
from sales_data_staging
where customer_name <> trim(customer_name);

select distinct product_line
from sales_data_staging
where product_line <> trim(product_line);

select distinct city
from sales_data_staging
where city <> trim(city);

select distinct country
from sales_data_staging
where country <> trim(country);

select distinct territory
from sales_data_staging
where territory <> trim(territory);

select distinct contact_first_name
from sales_data_staging
where contact_first_name <> trim(contact_first_name);

select distinct contact_last_name
from sales_data_staging
where contact_last_name <> trim(contact_last_name);

/* all the queries return no non-trimmed entries; we can conclude that additional blanks do not exist */

/* checking the status and product line column for repetition */

select distinct status
from sales_data_staging
order by status

select distinct product_line
from sales_data_staging
order by product_line

/* both queries do not return any repetitions; hence, there is no need to modify these two columns 
for repetitions */

/* checking country names */

select distinct country
from sales_data_staging
order by country;
/* this column is also already standardised, as all the countries appear only once and no undue repetition
exists. Hence, there is no need to modify this column as well */

select distinct city
from sales_data_staging
order by city; /* no inconsistency here */

select distinct state
from sales_data_staging
order by state
/* here we see a blank */

select *
from sales_data_staging
where state = ''

select country, state, count(*) as records
from sales_data_staging
where state = ''
group by country, state
order by records desc

/* In these countries, the data may not have recorded states, so it is better to convert them to null */

update sales_data_staging
set state = null 
where trim(state) = ''

select country, state, count(*) as records
from sales_data_staging
where state is null
group by country, state
order by records desc

select *
from sales_data_staging
where state is null

/* checking for address lines now */

select address_line_1, address_line_2 
from sales_data_staging

select address_line_1 
from sales_data_staging
where address_line_1 = '' or address_line_1 is null /* nothing blank here */

select  address_line_1, address_line_2 
from sales_data_staging
where address_line_2 = '' or address_line_2 is null /*lot of blanks here*/

update sales_data_staging
set address_line_2 = null
where trim(address_line_2) = '';

select address_line_1, address_line_2 
from sales_data_staging

 /* dates */
 /*range of date*/ 
select min(order_date) as first_order, max(order_date) as last_order
 from sales_data_staging

select count(*)
from sales_data_staging 
where order_date is null /* no row without an order date */

select distinct year_id, extract(year from order_date) as extracted_year
from sales_data_staging
order by year_id

select *
from sales_data_staging
where month_id <> extract(month from order_date)

select *
from sales_data_staging
where qtr_id <> extract(quarter from order_date)

/*the month and the quarter IDs are consistent with the timestamp because the above 2 show 0 rows */

---- THIS FINISHES THE DATA CLEANING PART OF THE PROJECT ----


------------------------------------------------------------------------------------------------------------
---------------------------------------- DATA ANALYSIS -----------------------------------------------------
------------------------------------------------------------------------------------------------------------


-- SECTION 1: COMPANY PERFORMANCE
/* Problem Statement
Analyse the performance of the business overall in general */

-- Business Question 1: What is the total revenue of the company ---
select sum(sales) as total_revenue
from sales_data_staging sd

--Business Question 2: Total Orders of the company
select count (distinct order_number) as total_orders
from sales_data_staging

--Business Question 3: No. of customers
select count(distinct customer_name) as total_customers
from sales_data_staging

-- Business Question 4: Average Order Value
select sum(sales)/ count(distinct order_number) as avg_order_value
from sales_data_staging

-- Business Question 5: Average Sales per Customer
select round(sum(sales)/ count(distinct customer_name), 2) as avg_sales_per_customer
from sales_data_staging

---SECTION 1 RESULTS: General Data on the business----
select 
sum(sales) as total_revenue,
count (distinct order_number) as total_orders,
count(distinct customer_name) as total_customers,
round(sum(sales)/ count(distinct order_number), 2) as avg_order_value,
round(sum(sales)/ count(distinct customer_name), 2) as avg_sales_per_customer
from sales_data_staging

---SECTION 2 TIME ANALYSIS ---
/* Here, we analyse the nature of the seasonal demand for the business */

--Yearly Revenue--
select year_id, count(distinct month_id) as months_available, sum(sales) as yearly_revenue
from sales_data_staging
group by year_id
order by year_id

--Quarterly Revenue--
select qtr_id, year_id, sum(sales) as quarterly_revenue, count (distinct month_id) as months_available
from sales_data_staging
group by year_id, qtr_id
order by year_id, qtr_id

--Monthly Revenue--
select month_id, year_id, sum(sales) as monthly_revenue
from sales_data_staging
group by year_id, month_id
order by year_id, month_id

---Highest Sales Month ---
select max(sales), month_id 
from sales_data_staging
group by month_id
order by month_id

--- SECTION 3 PRODUCT PERFORMANCE ---
/* Products which drive revenue */

-- Revenue by Product Line --
select product_line, sum(sales) as product_line_revenue
from sales_data_staging
group by product_line
order by product_line_revenue desc

-- Quantity Sold by Product Line --
select product_line, sum(quantity_ordered) as total_quantity_sold
from sales_data_staging
group by product_line
order by total_quantity_sold desc;

-- Average Revenue per order by Product Line --
select product_line, round(sum(sales)/count(distinct order_number), 2) as avg_revenue_per_order
from sales_data_staging
group by product_line
order by avg_revenue_per_order desc

-- Revenue by Deal Size --
select distinct deal_size, sum(sales) as sales_by_deal_size
from sales_data_staging
group by deal_size
order by sum(sales)

--Average Revenue by Deal Size--
select deal_size, round(sum(sales)/count(deal_size), 2) as avg_rev_deal_size
from sales_data_staging
group by deal_size
order by avg_rev_deal_size desc


---SECTION 4 CUSTOMER ANALYSIS AND SALES PERFORMANCE---

--Top 5 Customers by Revenue--
select customer_name, sum(sales) as revenue_customer
from sales_data_staging
group by customer_name
order by revenue_customer desc
limit 5

-- Top 5 Average Revenue per Customer Order--
select customer_name, round(sum(sales)/count(distinct order_number), 2) as avg_order_value
from sales_data_staging
group by customer_name
order by avg_order_value desc
limit 5

-- Average Customer Spend --
select round(sum(sales)/count(distinct customer_name), 2) as avg_cust_spend
from sales_data_staging

-- Distribution of order status --
select status, count(distinct order_number) as total_orders 
from sales_data_staging
group by status
order by total_orders desc

--- SECTION 5 GEOGRAPHICAL ANALYSIS ---
/* Best Performing Regions */

-- Revenue by Country (top 5) --
select country, sum(sales) as rev_country
from sales_data_staging
group by country
order by rev_country desc
limit 5

-- Revenue by Territory --
select territory, sum(sales) as rev_territory
from sales_data_staging
group by territory
order by rev_territory desc

-- Revenue by City --
select city, sum(sales) as rev_city
from sales_data_staging
group by city
order by rev_city desc
limit 5

------------------------------------------------------------------------------------------------------------
------------------------------------ PROJECT END------------------------------------------------------------
------------------------------------------------------------------------------------------------------------



