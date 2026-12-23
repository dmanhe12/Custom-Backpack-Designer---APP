-- Initial installation on a NEW schema. Stop on any error.
CREATE DATABASE packcraft CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_as_cs;
USE packcraft;
SET NAMES utf8mb4;

CREATE TABLE materials (
  name VARCHAR(64) PRIMARY KEY, surcharge INT UNSIGNED NOT NULL,
  texture_path VARCHAR(160) NOT NULL, description TEXT NOT NULL
);
CREATE TABLE colors (
  name VARCHAR(64) PRIMARY KEY, argb INT UNSIGNED NOT NULL,
  pattern_key VARCHAR(64), surcharge INT UNSIGNED NOT NULL
);
CREATE TABLE products (
  id VARCHAR(80) PRIMARY KEY, name VARCHAR(120) NOT NULL, category VARCHAR(80) NOT NULL,
  liters SMALLINT UNSIGNED NOT NULL, base_price INT UNSIGNED NOT NULL,
  default_color VARCHAR(64) NOT NULL, default_material VARCHAR(64) NOT NULL,
  description TEXT NOT NULL, options JSON NOT NULL,
  FOREIGN KEY(default_color) REFERENCES colors(name),
  FOREIGN KEY(default_material) REFERENCES materials(name)
);
CREATE TABLE accessories (
  id VARCHAR(100) PRIMARY KEY, name VARCHAR(100) NOT NULL,
  slot VARCHAR(64) NOT NULL, surcharge INT UNSIGNED NOT NULL
);
CREATE TABLE profiles (
  id CHAR(64) CHARACTER SET ascii PRIMARY KEY,
  local_user VARCHAR(255), display_name VARCHAR(150), email VARCHAR(320),
  notices BOOLEAN NOT NULL DEFAULT TRUE,
  updated_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3)
);
CREATE TABLE addresses (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  profile_id CHAR(64) CHARACTER SET ascii NOT NULL, address TEXT NOT NULL,
  FOREIGN KEY(profile_id) REFERENCES profiles(id)
);
CREATE TABLE designs (
  profile_id CHAR(64) CHARACTER SET ascii NOT NULL, design_key VARCHAR(100) NOT NULL,
  product_id VARCHAR(80) NOT NULL, name VARCHAR(255) NOT NULL,
  is_draft BOOLEAN NOT NULL, configuration JSON NOT NULL,
  PRIMARY KEY(profile_id,design_key),
  FOREIGN KEY(profile_id) REFERENCES profiles(id),
  FOREIGN KEY(product_id) REFERENCES products(id)
);
CREATE TABLE favorites (
  profile_id CHAR(64) CHARACTER SET ascii NOT NULL, product_id VARCHAR(80) NOT NULL,
  PRIMARY KEY(profile_id,product_id),
  FOREIGN KEY(profile_id) REFERENCES profiles(id),
  FOREIGN KEY(product_id) REFERENCES products(id)
);
CREATE TABLE cart_items (
  profile_id CHAR(64) CHARACTER SET ascii NOT NULL, line_no INT UNSIGNED NOT NULL,
  product_id VARCHAR(80) NOT NULL, quantity INT UNSIGNED NOT NULL CHECK(quantity>0),
  configuration JSON NOT NULL, PRIMARY KEY(profile_id,line_no),
  FOREIGN KEY(profile_id) REFERENCES profiles(id), FOREIGN KEY(product_id) REFERENCES products(id)
);
CREATE TABLE orders (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, profile_id CHAR(64) CHARACTER SET ascii NOT NULL,
  ordered_at DATETIME NOT NULL, total BIGINT UNSIGNED NOT NULL,
  method VARCHAR(100) NOT NULL, status VARCHAR(100) NOT NULL, address TEXT,
  FOREIGN KEY(profile_id) REFERENCES profiles(id)
);
CREATE TABLE order_items (
  order_id BIGINT UNSIGNED NOT NULL, line_no INT UNSIGNED NOT NULL,
  product_id VARCHAR(80) NOT NULL, quantity INT UNSIGNED NOT NULL CHECK(quantity>0),
  amount BIGINT UNSIGNED NOT NULL, configuration JSON NOT NULL,
  PRIMARY KEY(order_id,line_no), FOREIGN KEY(order_id) REFERENCES orders(id) ON DELETE CASCADE,
  FOREIGN KEY(product_id) REFERENCES products(id)
);
CREATE TABLE reviews (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, profile_id CHAR(64) CHARACTER SET ascii NOT NULL,
  product_id VARCHAR(80) NOT NULL, rating TINYINT UNSIGNED NOT NULL CHECK(rating BETWEEN 1 AND 5),
  comment TEXT, created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY(profile_id) REFERENCES profiles(id), FOREIGN KEY(product_id) REFERENCES products(id)
);
