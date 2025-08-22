## Firestore Index Management Guide

### Why You See Index Creation Links
Firestore requires indexes for complex queries. When your app makes queries that need indexes, Firestore provides links to create them automatically.

### Common Queries That Need Indexes in Your E-commerce App:

1. **Product Filtering:**
   ```
   products.where('isActive', '==', true).orderBy('createdAt', 'desc')
   ```

2. **Category Filtering:**
   ```
   categories.where('isActive', '==', true).orderBy('createdAt', 'desc')
   ```

3. **Order Status Filtering:**
   ```
   orders.where('status', '==', 'pending').orderBy('orderDate', 'desc')
   ```

### Solution Options:

#### Option 1: Create Indexes Manually (Recommended)
1. Go to Firebase Console → Firestore Database → Indexes
2. Click "Create Index"
3. Add these common indexes:

**Products Index:**
- Collection ID: `products`
- Fields: `isActive` (Ascending), `createdAt` (Descending)

**Categories Index:**
- Collection ID: `categories`
- Fields: `isActive` (Ascending), `createdAt` (Descending)

**Orders Index:**
- Collection ID: `orders`
- Fields: `status` (Ascending), `orderDate` (Descending)

**Users Index:**
- Collection ID: `users`
- Fields: `isAdmin` (Ascending), `createdAt` (Descending)

#### Option 2: Use Single Field Queries (Alternative)
Modify your services to avoid compound queries:

```dart
// Instead of: categories.where('isActive', '==', true).orderBy('createdAt')
// Use: categories.orderBy('createdAt') then filter in code
```

#### Option 3: Click the Links (Quick Fix)
When you see the index creation links in console:
1. Click the provided link
2. It will open Firebase Console
3. Click "Create Index"
4. Wait for index to build (usually 1-2 minutes)

### Best Practices:
- Create indexes during development, not production
- Monitor index usage in Firebase Console
- Delete unused indexes to save costs
- Use composite indexes only when necessary
