import { useState, useEffect } from 'react';
import { AuthProvider, useAuth } from './contexts/AuthContext.jsx';
import Header from './components/Layout/Header.jsx';
import BookCatalog from './components/Books/BookCatalog.jsx';
import ShoppingCart from './components/Cart/ShoppingCart.jsx';
import CheckoutModal from './components/Checkout/CheckoutModal.jsx';
import OrderHistory from './components/Orders/OrderHistory.jsx';
import AdminPanel from './components/Admin/AdminPanel.jsx';
import AuthModal from './components/Auth/AuthModal.jsx';
import { supabase } from './lib/supabase';

function AppContent() {
  const [showAuthModal, setShowAuthModal] = useState(false);
  const [showCart, setShowCart] = useState(false);
  const [showCheckout, setShowCheckout] = useState(false);
  const [showOrders, setShowOrders] = useState(false);
  const [showAdmin, setShowAdmin] = useState(false);
  const [cartItemCount, setCartItemCount] = useState(0);
  const [catalogKey, setCatalogKey] = useState(0);
  const { user } = useAuth();

  useEffect(() => {
    if (user) {
      loadCartCount();
    } else {
      setCartItemCount(0);
    }
  }, [user]);

  const loadCartCount = async () => {
    if (!user) return;

    try {
      const { data, error } = await supabase
        .from('cart_items')
        .select('quantity')
        .eq('user_id', user.id);

      if (error) throw error;

      const total = data?.reduce((sum, item) => sum + item.quantity, 0) || 0;
      setCartItemCount(total);
    } catch (error) {
      console.error('Error loading cart count:', error);
    }
  };

  const handleAddToCart = async (bookId) => {
    if (!user) {
      setShowAuthModal(true);
      return;
    }

    try {
      const { data: existingItem, error: fetchError } = await supabase
        .from('cart_items')
        .select('id, quantity')
        .eq('user_id', user.id)
        .eq('book_id', bookId)
        .maybeSingle();

      if (fetchError) throw fetchError;

      if (existingItem) {
        const { error } = await supabase
          .from('cart_items')
          .update({ quantity: existingItem.quantity + 1 })
          .eq('id', existingItem.id);

        if (error) throw error;
      } else {
        const { error } = await supabase
          .from('cart_items')
          .insert({
            user_id: user.id,
            book_id: bookId,
            quantity: 1,
          });

        if (error) throw error;
      }

      await loadCartCount();
    } catch (error) {
      console.error('Error adding to cart:', error);
    }
  };

  const handleCheckoutSuccess = () => {
    loadCartCount();
    setCatalogKey((prev) => prev + 1);
  };

  return (
    <div className="min-h-screen bg-gray-50">
      <Header
        onAuthClick={() => setShowAuthModal(true)}
        onCartClick={() => setShowCart(true)}
        onAdminClick={() => setShowAdmin(true)}
        onOrdersClick={() => setShowOrders(true)}
        cartItemCount={cartItemCount}
      />

      <BookCatalog key={catalogKey} onAddToCart={handleAddToCart} />

      <AuthModal isOpen={showAuthModal} onClose={() => setShowAuthModal(false)} />

      <ShoppingCart
        isOpen={showCart}
        onClose={() => setShowCart(false)}
        onCheckout={() => setShowCheckout(true)}
        onCartUpdate={loadCartCount}
      />

      <CheckoutModal
        isOpen={showCheckout}
        onClose={() => setShowCheckout(false)}
        onSuccess={handleCheckoutSuccess}
      />

      <OrderHistory isOpen={showOrders} onClose={() => setShowOrders(false)} />

      <AdminPanel
        isOpen={showAdmin}
        onClose={() => setShowAdmin(false)}
        onUpdate={() => setCatalogKey((prev) => prev + 1)}
      />
    </div>
  );
}

function App() {
  return (
    <AuthProvider>
      <AppContent />
    </AuthProvider>
  );
}

export default App;
