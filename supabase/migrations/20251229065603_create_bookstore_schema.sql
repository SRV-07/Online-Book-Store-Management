/*
  # Online Bookstore Schema

  ## Overview
  Complete e-commerce database schema for an online bookstore with user authentication,
  shopping cart, orders, and admin management capabilities.

  ## New Tables

  ### 1. profiles
  Extends auth.users with additional user information and role management
  - `id` (uuid, primary key) - References auth.users.id
  - `full_name` (text) - User's full name
  - `role` (text) - User role: 'customer' or 'admin'
  - `created_at` (timestamptz) - Account creation timestamp

  ### 2. books
  Complete book catalog with inventory management
  - `id` (uuid, primary key) - Unique book identifier
  - `title` (text) - Book title
  - `author` (text) - Book author
  - `description` (text) - Detailed book description
  - `price` (numeric) - Book price
  - `stock` (integer) - Available inventory count
  - `cover_image_url` (text) - Book cover image URL
  - `isbn` (text) - ISBN number (optional)
  - `category` (text) - Book category/genre
  - `created_at` (timestamptz) - When book was added

  ### 3. cart_items
  Shopping cart for authenticated users
  - `id` (uuid, primary key) - Cart item identifier
  - `user_id` (uuid) - References auth.users.id
  - `book_id` (uuid) - References books.id
  - `quantity` (integer) - Number of books in cart
  - `created_at` (timestamptz) - When item was added to cart

  ### 4. orders
  Customer order records
  - `id` (uuid, primary key) - Order identifier
  - `user_id` (uuid) - References auth.users.id
  - `total_amount` (numeric) - Total order amount
  - `status` (text) - Order status: 'pending', 'completed', 'cancelled'
  - `payment_method` (text) - Payment method used
  - `created_at` (timestamptz) - Order creation timestamp

  ### 5. order_items
  Individual items within each order
  - `id` (uuid, primary key) - Order item identifier
  - `order_id` (uuid) - References orders.id
  - `book_id` (uuid) - References books.id
  - `quantity` (integer) - Number of books ordered
  - `price_at_purchase` (numeric) - Price at time of purchase
  - `created_at` (timestamptz) - When item was ordered

  ## Security

  ### Row Level Security (RLS)
  All tables have RLS enabled with restrictive policies:

  #### profiles
  - Users can view their own profile
  - Users can update their own profile
  - Users can insert their own profile during signup

  #### books
  - Anyone can view books (public catalog)
  - Only admins can insert, update, or delete books

  #### cart_items
  - Users can only view/modify their own cart items

  #### orders
  - Users can view their own orders
  - Users can create their own orders
  - Admins can view all orders

  #### order_items
  - Users can view items from their own orders
  - Admins can view all order items

  ## Notes
  1. All timestamps use timestamptz for timezone awareness
  2. Prices use numeric type for precision
  3. Foreign keys ensure referential integrity
  4. Indexes added for common query patterns
  5. Stock levels must be managed during checkout
*/

-- Create profiles table
CREATE TABLE IF NOT EXISTS profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL,
  role text NOT NULL DEFAULT 'customer' CHECK (role IN ('customer', 'admin')),
  created_at timestamptz DEFAULT now()
);

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own profile"
  ON profiles FOR SELECT
  TO authenticated
  USING (auth.uid() = id);

CREATE POLICY "Users can update own profile"
  ON profiles FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can insert own profile"
  ON profiles FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = id);

-- Create books table
CREATE TABLE IF NOT EXISTS books (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  author text NOT NULL,
  description text,
  price numeric(10, 2) NOT NULL CHECK (price > 5),
  stock integer NOT NULL DEFAULT 0 CHECK (stock >= 0),
  cover_image_url text,
  isbn text,
  category text,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE books ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can view books"
  ON books FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Admins can insert books"
  ON books FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

CREATE POLICY "Admins can update books"
  ON books FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

CREATE POLICY "Admins can delete books"
  ON books FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Create cart_items table
CREATE TABLE IF NOT EXISTS cart_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  book_id uuid NOT NULL REFERENCES books(id) ON DELETE CASCADE,
  quantity integer NOT NULL DEFAULT 1 CHECK (quantity > 0),
  created_at timestamptz DEFAULT now(),
  UNIQUE(user_id, book_id)
);

ALTER TABLE cart_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own cart"
  ON cart_items FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert to own cart"
  ON cart_items FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own cart"
  ON cart_items FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete from own cart"
  ON cart_items FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);

-- Create orders table
CREATE TABLE IF NOT EXISTS orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  total_amount numeric(10, 2) NOT NULL CHECK (total_amount >= 0),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'completed', 'cancelled')),
  payment_method text NOT NULL,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE orders ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own orders"
  ON orders FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Admins can view all orders"
  ON orders FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

CREATE POLICY "Users can create own orders"
  ON orders FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

-- Create order_items table
CREATE TABLE IF NOT EXISTS order_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  book_id uuid NOT NULL REFERENCES books(id) ON DELETE CASCADE,
  quantity integer NOT NULL CHECK (quantity > 0),
  price_at_purchase numeric(10, 2) NOT NULL CHECK (price_at_purchase >= 0),
  created_at timestamptz DEFAULT now()
);

ALTER TABLE order_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own order items"
  ON order_items FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM orders
      WHERE orders.id = order_items.order_id
      AND orders.user_id = auth.uid()
    )
  );

CREATE POLICY "Admins can view all order items"
  ON order_items FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

CREATE POLICY "Users can insert own order items"
  ON order_items FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM orders
      WHERE orders.id = order_items.order_id
      AND orders.user_id = auth.uid()
    )
  );

-- Create indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_cart_items_user_id ON cart_items(user_id);
CREATE INDEX IF NOT EXISTS idx_orders_user_id ON orders(user_id);
CREATE INDEX IF NOT EXISTS idx_order_items_order_id ON order_items(order_id);
CREATE INDEX IF NOT EXISTS idx_books_category ON books(category);
CREATE INDEX IF NOT EXISTS idx_books_title ON books(title);
CREATE INDEX IF NOT EXISTS idx_books_author ON books(author);

-- Insert sample books data
INSERT INTO books (id, title, author, description, price, stock, cover_image_url, isbn, category) VALUES
  ('550e8400-e29b-41d4-a716-446655440000', 'The Great Gatsby', 'F. Scott Fitzgerald', 'A classic American novel set in the Jazz Age, exploring themes of wealth, love, and the American Dream.', 800, 25, 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?w=400', '978-0-7432-7356-5', 'Fiction'),
  ('550e8400-e29b-41d4-a716-446655440001', 'To Kill a Mockingbird', 'Harper Lee', 'A powerful story about racial injustice and childhood innocence in the American South.', 500, 30, 'https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=400', '978-0-06-112008-4', 'Fiction'),
  ('550e8400-e29b-41d4-a716-446655440002', '1984', 'George Orwell', 'A dystopian novel about totalitarianism, surveillance, and the power of language.', 1500, 20, 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400', '978-0-452-28423-4', 'Science Fiction'),
  ('550e8400-e29b-41d4-a716-446655440003', 'Pride and Prejudice', 'Jane Austen', 'A romantic novel about manners, upbringing, morality, and marriage in early 19th-century England.', 600, 35, 'https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=400', '978-0-14-143951-8', 'Romance'),
  ('550e8400-e29b-41d4-a716-446655440004', 'The Catcher in the Rye', 'J.D. Salinger', 'A controversial novel about teenage rebellion and alienation.', 1600, 28, 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?w=400', '978-0-316-76948-0', 'Fiction'),
  ('550e8400-e29b-41d4-a716-446655440005', 'Harry Potter and the Philosopher''s Stone', 'J.K. Rowling', 'The first book in the Harry Potter series, following a young wizard''s adventures at Hogwarts.', 500, 40, 'https://images.unsplash.com/photo-1621351183012-e2f9972dd9bf?w=400', '978-0-7475-3269-9', 'Fantasy'),
  ('550e8400-e29b-41d4-a716-446655440006', 'The Lord of the Rings: The Fellowship of the Ring', 'J.R.R. Tolkien', 'The first volume of the epic fantasy trilogy about Middle-earth.', 1500, 15, 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400', '978-0-544-00203-5', 'Fantasy'),
  ('550e8400-e29b-41d4-a716-446655440007', 'Dune', 'Frank Herbert', 'A science fiction epic about politics, religion, and ecology on the desert planet Arrakis.', 1500, 22, 'https://images.unsplash.com/photo-1446776653964-20c1d3a81b06?w=400', '978-0-441-17271-9', 'Science Fiction'),
  ('550e8400-e29b-41d4-a716-446655440008', 'The Hitchhiker''s Guide to the Galaxy', 'Douglas Adams', 'A comedic science fiction series about the misadventures of Arthur Dent.', 1500, 18, 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400', '978-0-345-39180-3', 'Science Fiction'),
  ('550e8400-e29b-41d4-a716-446655440009', 'The Alchemist', 'Paulo Coelho', 'A philosophical novel about following one''s dreams and finding one''s destiny.', 850, 32, 'https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=400', '978-0-06-112241-5', 'Philosophy'),
  ('550e8400-e29b-41d4-a716-446655440010', 'Sapiens: A Brief History of Humankind', 'Yuval Noah Harari', 'An exploration of the history of our species from the Stone Age to the modern age.', 500, 12, 'https://images.unsplash.com/photo-1589998059171-988d887df646?w=400', '978-0-06-231609-7', 'Non-Fiction'),
  ('550e8400-e29b-41d4-a716-446655440011', 'Educated', 'Tara Westover', 'A memoir about a woman who grows up in a survivalist family and eventually gets a PhD from Cambridge.', 900, 24, 'https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=400', '978-0-399-59050-4', 'Biography'),
  ('550e8400-e29b-41d4-a716-446655440012', 'Atomic Habits', 'James Clear', 'A practical guide to building good habits and breaking bad ones.', 750, 45, 'https://images.unsplash.com/photo-1589998059171-988d887df646?w=400', '978-0-7352-1129-2', 'Self-Help'),
  ('550e8400-e29b-41d4-a716-446655440013', 'The Psychology of Money', 'Morgan Housel', 'Timeless lessons on wealth, greed, and happiness.', 500, 27, 'https://images.unsplash.com/photo-1589998059171-988d887df646?w=400', '978-0-85719-768-9', 'Finance'),
  ('550e8400-e29b-41d4-a716-446655440014', 'Thinking, Fast and Slow', 'Daniel Kahneman', 'A groundbreaking exploration of how we think, make decisions, and perceive the world.', 500, 16, 'https://images.unsplash.com/photo-1589998059171-988d887df646?w=400', '978-0-374-27563-1', 'Psychology'),
  ('550e8400-e29b-41d4-a716-446655440015', 'The Midnight Library', 'Matt Haig', 'A novel about all the choices that go into a life well lived.', 800, 21, 'https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=400', '978-0-525-55947-4', 'Fiction'),
  ('550e8400-e29b-41d4-a716-446655440016', 'Where the Crawdads Sing', 'Delia Owens', 'A mystery about a young woman who raised herself in the marshes of North Carolina.', 500, 33, 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?w=400', '978-0-7352-1909-0', 'Mystery'),
  ('550e8400-e29b-41d4-a716-446655440017', 'The Seven Husbands of Evelyn Hugo', 'Taylor Jenkins Reid', 'A reclusive Hollywood icon finally tells her story.', 700, 29, 'https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=400', '978-1-5011-3970-9', 'Fiction'),
  ('550e8400-e29b-41d4-a716-446655440018', 'Circe', 'Madeline Miller', 'The story of the witch Circe from Greek mythology.', 1500, 19, 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400', '978-0-316-55634-7', 'Fantasy'),
  ('550e8400-e29b-41d4-a716-446655440019', 'The Song of Achilles', 'Madeline Miller', 'A reimagining of Homer''s Iliad from Patroclus''s perspective.', 1500, 23, 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400', '978-0-06-206062-4', 'Fantasy');

-- All sample data removed - add books through the admin panel